/**
 * @format
 */

'use strict';

// Checks that a package folder is ready to publish as @wanderlogapp/react-native:
// it has our name and version, and the files scripts/build-package.js
// generates.
//
// The app's Android build downloads react-android at ReactAndroid's
// VERSION_NAME. If that's still upstream's version (e.g., 0.86.3) while
// package.json says 0.86.3-wanderlog.4, the package installs and builds fine,
// but Android quietly runs upstream's react-android from Maven Central instead
// of our build on GitLab. That happened with 0.86.3-wanderlog.3 and .4.
//
// Runs as package.json's prepublishOnly, so a manual `npm publish` from
// packages/react-native checks this too. scripts/wanderlog-release.sh also runs
// it on the packed tarball before publishing.
//
// Usage: node wanderlog-check-package.js [packageDir]

const fs = require('fs');
const path = require('path');

const packageName = '@wanderlogapp/react-native';

function main() {
  const packageDir = path.resolve(process.argv[2] ?? '.');
  const {name, version} = JSON.parse(
    fs.readFileSync(path.join(packageDir, 'package.json'), 'utf8'),
  );
  const gradleProperties = fs.readFileSync(
    path.join(packageDir, 'ReactAndroid', 'gradle.properties'),
    'utf8',
  );
  const versionName =
    gradleProperties.match(/^VERSION_NAME=(.*)$/m)?.[1] ?? null;

  const problems = [];
  if (name !== packageName) {
    problems.push(`package.json's name is ${name}, not ${packageName}`);
  }
  if (!/-wanderlog\.\d+$/.test(version)) {
    problems.push(
      `package.json's version ${version} doesn't end in -wanderlog.<number>`,
    );
  }
  if (versionName !== version) {
    problems.push(
      `ReactAndroid/gradle.properties has VERSION_NAME=${versionName}, but package.json's version is ${version}`,
    );
  }
  for (const {file, reason} of generatedFiles) {
    if (!fs.existsSync(path.join(packageDir, file))) {
      problems.push(`${file} is missing, ${reason}`);
    }
  }
  if (problems.length > 0) {
    console.error(
      `${packageDir} isn't ready to publish:\n${problems
        .map(problem => `- ${problem}`)
        .join(
          '\n',
        )}\n\nPublish with scripts/wanderlog-release.sh, which builds the package and sets these. See https://app.notion.com/p/wanderlog/Patching-React-Native-17b4797ed24d481eb2155c9daec1ba98`,
    );
    process.exit(1);
  }
}

// One file from each step of scripts/build-package.js. Git ignores these, so
// they're only here if that script ran. A package without them still
// publishes, but breaks the app's builds, and npm never lets us reuse the
// version number
const generatedFiles = [
  {
    file: 'sdks/hermesc/osx-bin/hermesc',
    reason: 'so release builds can\'t compile JavaScript to Hermes bytecode',
  },
  {
    file: 'React/FBReactNativeSpec/FBReactNativeSpecJSI.h',
    reason: 'so iOS builds fail with "Codegen did not run properly"',
  },
  {
    file: 'types_generated/index.d.ts',
    reason: 'so the app has no TypeScript types for react-native',
  },
  {
    file: 'Libraries/vendor/core/ErrorUtils.js',
    reason: 'so `yarn build` probably didn\'t run',
  },
];

if (require.main === module) {
  main();
}
