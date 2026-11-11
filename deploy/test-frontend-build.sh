#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "${tmp_dir}"' EXIT
mkdir -p "${tmp_dir}/bin" "${tmp_dir}/project/frontend"

# Exercise the deploy helper with a fake pnpm so an install or test failure
# cannot accidentally be followed by a production frontend build.
sed -n '/^build_frontend_for_deploy() {/,/^}/p' "${SCRIPT_DIR}/deploy-1g.sh" > "${tmp_dir}/function.sh"
cat > "${tmp_dir}/bin/pnpm" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "${PNPM_TEST_LOG}"
case "$*" in
  'install --frozen-lockfile --prefer-offline')
    [ "${PNPM_TEST_FAIL_INSTALL:-0}" != 1 ]
    ;;
  'exec vitest run src/i18n/__tests__/runtimeInterpolation.spec.ts')
    [ "${PNPM_TEST_FAIL_I18N:-0}" != 1 ]
    ;;
  'exec vite build --config vite.config.ts')
    [ "${VITE_DISABLE_CHECKER:-}" = true ]
    ;;
  *) exit 1 ;;
esac
MOCK
chmod +x "${tmp_dir}/bin/pnpm"

export ROOT_DIR="${tmp_dir}/project"
export PNPM_TEST_LOG="${tmp_dir}/pnpm.log"
export PATH="${tmp_dir}/bin:${PATH}"
source "${tmp_dir}/function.sh"

build_frontend_for_deploy
expected=$'install --frozen-lockfile --prefer-offline\nexec vitest run src/i18n/__tests__/runtimeInterpolation.spec.ts\nexec vite build --config vite.config.ts'
[ "$(cat "${PNPM_TEST_LOG}")" = "${expected}" ]

: > "${PNPM_TEST_LOG}"
if PNPM_TEST_FAIL_INSTALL=1 build_frontend_for_deploy; then
  echo "frontend build continued after lockfile installation failed" >&2
  exit 1
fi
[ "$(cat "${PNPM_TEST_LOG}")" = 'install --frozen-lockfile --prefer-offline' ]

: > "${PNPM_TEST_LOG}"
if PNPM_TEST_FAIL_I18N=1 build_frontend_for_deploy; then
  echo "frontend build continued after interpolation test failed" >&2
  exit 1
fi
! grep -q 'exec vite build' "${PNPM_TEST_LOG}"

echo "Frontend lockfile and interpolation build checks passed"
