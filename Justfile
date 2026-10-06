app_name := "Zeigefinger"
bundle_id := "com.r16t.zeigefinger"
app := ".build/" + app_name + ".app"
dev_identity := "Zeigefinger Development"
release_flags := "-c release --arch arm64 --arch x86_64"
version := `(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' 2>/dev/null || echo v0.0.0) | sed 's/^v//'`
build_number := `git rev-list --count HEAD 2>/dev/null || echo 0`

[private]
default:
    @just --list

[doc("Build the universal (arm64 + x86_64) release executable")]
build:
    swift build {{release_flags}}

[doc("Assemble and sign Zeigefinger.app (development identity if present, else ad-hoc)")]
app: build
    rm -rf {{app}}
    mkdir -p {{app}}/Contents/MacOS {{app}}/Contents/Resources
    cp "$(swift build {{release_flags}} --show-bin-path)/{{app_name}}" {{app}}/Contents/MacOS/
    cp -R "$(swift build {{release_flags}} --show-bin-path)"/*.bundle {{app}}/Contents/Resources/
    cp Resources/Info.plist {{app}}/Contents/
    plutil -replace CFBundleShortVersionString -string {{version}} {{app}}/Contents/Info.plist
    plutil -replace CFBundleVersion -string {{build_number}} {{app}}/Contents/Info.plist
    rm -rf .build/icon
    mkdir -p .build/icon
    xcrun actool Resources/AppIcon.icon --compile .build/icon --platform macosx \
        --minimum-deployment-target 26.0 --app-icon AppIcon \
        --output-partial-info-plist .build/icon/partial.plist >/dev/null
    cp .build/icon/Assets.car .build/icon/AppIcon.icns {{app}}/Contents/Resources/
    codesign --force --options runtime --entitlements Resources/{{app_name}}.entitlements \
        --sign "$(security find-certificate -c '{{dev_identity}}' >/dev/null 2>&1 && echo '{{dev_identity}}' || echo -)" {{app}}

[doc("Build and launch Zeigefinger.app")]
run: app
    pkill -x {{app_name}} || true
    while pgrep -x {{app_name}} >/dev/null; do sleep 0.1; done
    open {{app}}

[doc("Run unit tests")]
test:
    swift test

[doc("Format all Swift sources in place")]
fmt:
    swift format format --in-place --recursive --parallel Package.swift Sources Tests

[doc("Lint Swift sources; fails on any finding")]
lint:
    swift format lint --strict --recursive --parallel Package.swift Sources Tests

[doc("Lint, then build and test with warnings as errors")]
check: lint
    swift test -Xswiftc -warnings-as-errors

[doc("Verify the code signature of Zeigefinger.app")]
verify: app
    codesign --verify --strict --verbose=2 {{app}}

[doc("Launch the built app and check that it stays up and settles below 2% median idle CPU within 30 s")]
smoke: app
    #!/usr/bin/env bash
    set -euo pipefail
    plutil -lint Resources/Info.plist Resources/{{app_name}}.entitlements
    {{app}}/Contents/MacOS/{{app_name}} &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || true' EXIT
    for attempt in 1 2 3 4 5 6; do
        sleep 5
        kill -0 "$pid"
        cpu="$(/usr/bin/top -l 6 -s 1 -pid "$pid" -stats cpu | awk '$1 ~ /^[0-9.]+$/ { print $1 }' | tail -5 | sort -n | sed -n 3p)"
        echo "{{app_name}} is running, median idle CPU ${cpu}% (check $attempt)"
        if awk -v cpu="$cpu" 'BEGIN { exit !(cpu < 2) }'; then exit 0; fi
    done
    exit 1

[doc("Zip Zeigefinger.app for distribution as a CI artifact")]
zip: app
    ditto -c -k --keepParent {{app}} .build/{{app_name}}.zip

[doc("Package Zeigefinger.app into a drag-to-Applications disk image")]
dmg: app
    #!/usr/bin/env bash
    set -euo pipefail
    staging="$(mktemp -d)"
    trap 'rm -rf "$staging"' EXIT
    ditto {{app}} "$staging/{{app_name}}.app"
    ln -s /Applications "$staging/Applications"
    rm -f .build/{{app_name}}.dmg
    hdiutil create -volname {{app_name}} -srcfolder "$staging" -fs HFS+ -format UDZO .build/{{app_name}}.dmg

[doc("Create a self-signed code-signing identity so permissions survive rebuilds")]
dev-cert:
    #!/usr/bin/env bash
    set -euo pipefail
    if security find-certificate -c "{{dev_identity}}" >/dev/null 2>&1; then
        echo "{{dev_identity}} already exists"
        exit 0
    fi
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    pass="$(openssl rand -hex 16)"
    export pass
    openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN={{dev_identity}}" \
        -addext "basicConstraints=critical,CA:false" \
        -addext "keyUsage=critical,digitalSignature" \
        -addext "extendedKeyUsage=critical,codeSigning" \
        -keyout "$tmp/key.pem" -out "$tmp/cert.pem"
    openssl pkcs12 -export -legacy -inkey "$tmp/key.pem" -in "$tmp/cert.pem" \
        -name "{{dev_identity}}" -out "$tmp/identity.p12" -passout env:pass
    security import "$tmp/identity.p12" -k login.keychain-db -P "$pass" -T /usr/bin/codesign -x

[doc("Print the app version and build number that the next build gets")]
version:
    @echo "{{version}} ({{build_number}})"

[doc("Tag the current commit as release vX.Y.Z; it must be higher than the last release")]
tag new_version:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ ! "{{new_version}}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
        echo "Not a release version (MAJOR.MINOR.PATCH): {{new_version}}" >&2
        exit 1
    fi
    if ! git diff --quiet || ! git diff --cached --quiet; then
        echo "Commit your changes before tagging" >&2
        exit 1
    fi
    last="{{version}}"
    if [[ "$last" == "{{new_version}}" || "$(printf '%s\n%s\n' "$last" "{{new_version}}" | sort -V | tail -1)" != "{{new_version}}" ]]; then
        echo "{{new_version}} must be higher than the last release $last" >&2
        exit 1
    fi
    git tag -a "v{{new_version}}" -m "{{app_name}} {{new_version}}"
    echo "Tagged v{{new_version}}"

[doc("Talk MCP to the running app through `Zeigefinger mcp`: initialize, list tools, call one tool")]
mcp-probe client="probe" tool="context" arguments="{}":
    #!/usr/bin/env bash
    set -euo pipefail
    {
        printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"{{client}}","version":"1"}}}'
        sleep 0.5
        printf '%s\n' '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
            '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
            '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"{{tool}}","arguments":{{arguments}}}}'
        sleep 4
    } | {{app}}/Contents/MacOS/{{app_name}} mcp

[doc("Reset all granted permissions for Zeigefinger")]
reset:
    tccutil reset All {{bundle_id}}

[doc("Show the onboarding again on the next launch")]
reset-onboarding:
    defaults delete {{bundle_id}} onboardingCompleted || true
