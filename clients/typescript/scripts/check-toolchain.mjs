import { existsSync } from 'node:fs';
import { resolve } from 'node:path';
import process from 'node:process';

function parseVersion(version) {
  const match = /^(\d+)\.(\d+)\.(\d+)$/.exec(version ?? '');
  return match ? match.slice(1).map(Number) : undefined;
}

function isSupportedVersion(version, minimum) {
  if (!version || version[0] !== minimum[0]) {
    return false;
  }

  for (let index = 1; index < minimum.length; index++) {
    if (version[index] !== minimum[index]) {
      return version[index] > minimum[index];
    }
  }

  return true;
}

if (existsSync(resolve(process.cwd(), '.npmrc'))) {
  const userAgent = process.env.npm_config_user_agent ?? '';
  const npmVersion = /\bnpm\/(\d+\.\d+\.\d+)(?:\s|$)/.exec(userAgent)?.[1];
  const nodeSupported = isSupportedVersion(parseVersion(process.versions.node), [24, 23, 0]);
  const npmSupported = isSupportedVersion(parseVersion(npmVersion), [11, 21, 3]);

  if (!nodeSupported || !npmSupported) {
    console.error(
      `This checkout requires Node.js ^24.23.0 and npm ^11.21.3; found Node.js ${process.versions.node} and npm ${npmVersion ?? 'unavailable'}.`,
    );
    process.exitCode = 1;
  }
}
