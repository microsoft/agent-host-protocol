import assert from 'node:assert/strict';
import test from 'node:test';
import { parseGenerateArgs } from './generate-args.js';

test('parseGenerateArgs enables generateAll when no target flags are passed', () => {
  const defaults = parseGenerateArgs([]);
  assert.equal(defaults.generateAll, true);
  assert.equal(defaults.allowMissingFormatter, false);

  const withFormatterFlag = parseGenerateArgs(['--allow-missing-formatter']);
  assert.equal(withFormatterFlag.generateAll, true);
  assert.equal(withFormatterFlag.allowMissingFormatter, true);
});

test('parseGenerateArgs scopes generation when specific target flags are passed', () => {
  const docsAndSchema = parseGenerateArgs(['--docs', '--schema']);
  assert.equal(docsAndSchema.generateAll, false);
  assert.equal(docsAndSchema.docsOnly, true);
  assert.equal(docsAndSchema.schemaOnly, true);
  assert.equal(docsAndSchema.dotnetOnly, false);

  const dotnetCheck = parseGenerateArgs(['--dotnet', '--allow-missing-formatter']);
  assert.equal(dotnetCheck.generateAll, false);
  assert.equal(dotnetCheck.dotnetOnly, true);
  assert.equal(dotnetCheck.allowMissingFormatter, true);
});

test('parseGenerateArgs rejects unknown or misspelled CLI flags instead of silently running all generators', () => {
  assert.throws(
    () => parseGenerateArgs(['--doc']),
    /Unknown generate flag\(s\): --doc/,
  );
  assert.throws(
    () => parseGenerateArgs(['--dotnet', '--bogus']),
    /Unknown generate flag\(s\): --bogus/,
  );
  assert.throws(
    () => parseGenerateArgs(['typescript']),
    /Unknown generate flag\(s\): typescript/,
  );
});
