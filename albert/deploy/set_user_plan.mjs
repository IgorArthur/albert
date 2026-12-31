#!/usr/bin/env node
/**
 * Grant or revoke a user's `plan` (e.g., `dev` for unlimited Coach chat)
 * in Firestore, with optional expiration (`planExpiresAt`).
 *
 * Uses zero external npm dependencies (built-in Node crypto + fetch).
 *
 * Usage:
 *   node deploy/set_user_plan.mjs --email tester@example.com --plan dev
 *   node deploy/set_user_plan.mjs --email tester@example.com --plan dev --days 30
 *   node deploy/set_user_plan.mjs --uid <FIREBASE_UID> --plan free
 *
 * Auth:
 *   Reads service account JSON from GOOGLE_APPLICATION_CREDENTIALS or
 *   ~/.config/compasso/albert-play-service-account.json.
 *   Requires Firebase Auth Admin + Cloud Datastore User IAM permissions.
 */

import { createSign } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, resolve } from 'node:path';

function parseArgs(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a.startsWith('--') && i + 1 < argv.length) {
      args[a.slice(2)] = argv[++i];
    } else if (a === '--help' || a === '-h') {
      args.help = 'true';
    }
  }
  return args;
}

function base64Url(input) {
  return Buffer.from(input)
    .toString('base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');
}

async function getAccessToken(sa) {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claimSet = base64Url(
    JSON.stringify({
      iss: sa.client_email,
      scope: [
        'https://www.googleapis.com/auth/datastore',
        'https://www.googleapis.com/auth/identitytoolkit',
      ].join(' '),
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );

  const sign = createSign('RSA-SHA256');
  sign.update(`${header}.${claimSet}`);
  const signature = base64Url(sign.sign(sa.private_key));
  const jwt = `${header}.${claimSet}.${signature}`;

  const resp = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });

  if (!resp.ok) {
    throw new Error(`OAuth token error (${resp.status}): ${await resp.text()}`);
  }
  const data = await resp.json();
  return data.access_token;
}

async function lookupUidByEmail(projectId, token, email) {
  const url = `https://identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:lookup`;
  const resp = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ email: [email] }),
  });

  if (!resp.ok) {
    throw new Error(`Auth lookup error (${resp.status}): ${await resp.text()}`);
  }
  const data = await resp.json();
  const user = data.users?.[0];
  if (!user?.localId) {
    throw new Error(`No Firebase Auth user found for email: ${email}`);
  }
  return user.localId;
}

async function updateUserPlan(projectId, token, uid, plan, expiresAtIso) {
  const params = new URLSearchParams();
  params.append('updateMask.fieldPaths', 'plan');
  params.append('updateMask.fieldPaths', 'planExpiresAt');

  const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/users/${uid}?${params}`;
  const fields = {
    plan: { stringValue: plan },
    planExpiresAt: expiresAtIso
      ? { stringValue: expiresAtIso }
      : { nullValue: null },
  };

  const resp = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields }),
  });

  if (!resp.ok) {
    throw new Error(`Firestore update error (${resp.status}): ${await resp.text()}`);
  }
  return resp.json();
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help || (!args.email && !args.uid) || !args.plan) {
    console.log(
      'Usage: node deploy/set_user_plan.mjs (--email <email> | --uid <uid>) --plan <dev|free> [--days <N>]',
    );
    process.exit(args.help ? 0 : 1);
  }

  const allowedPlans = new Set(['dev', 'free']);
  if (!allowedPlans.has(args.plan)) {
    throw new Error(`Invalid --plan "${args.plan}". Use "dev" or "free".`);
  }

  let expiresAtIso = null;
  if (args.days !== undefined) {
    const days = Number(args.days);
    if (!Number.isFinite(days) || days <= 0) {
      throw new Error(`Invalid --days "${args.days}". Must be a positive number.`);
    }
    if (args.plan === 'dev') {
      expiresAtIso = new Date(Date.now() + days * 86_400_000).toISOString();
    }
  }

  const configPath = resolve('deploy/release_config.json');
  const projectId =
    args.project ??
    (existsSync(configPath)
      ? JSON.parse(readFileSync(configPath, 'utf8')).firebase?.projectId
      : null) ??
    'albert-app-eefaf';

  const saPath =
    process.env.GOOGLE_APPLICATION_CREDENTIALS ??
    join(homedir(), '.config', 'compasso', 'albert-play-service-account.json');

  if (!existsSync(saPath)) {
    throw new Error(
      `Service account JSON not found at ${saPath}. Set GOOGLE_APPLICATION_CREDENTIALS.`,
    );
  }

  const sa = JSON.parse(readFileSync(saPath, 'utf8'));
  const token = await getAccessToken(sa);
  const uid = args.uid ?? (await lookupUidByEmail(projectId, token, args.email));

  await updateUserPlan(projectId, token, uid, args.plan, expiresAtIso);

  console.log(
    `Updated users/${uid} in ${projectId}: plan=${args.plan}` +
      (expiresAtIso ? `, planExpiresAt=${expiresAtIso}` : ' (no expiration)'),
  );
}

main().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
