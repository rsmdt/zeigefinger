app_name := "Zeigefinger"
bundle_id := "com.r16t.zeigefinger"
app := ".build/" + app_name + ".app"
dev_identity := "Zeigefinger Development"
release_flags := "-c release --arch arm64 --arch x86_64"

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

[doc("Reset all granted permissions for Zeigefinger")]
reset:
    tccutil reset All {{bundle_id}}

[doc("Show the onboarding again on the next launch")]
reset-onboarding:
    defaults delete {{bundle_id}} onboardingCompleted || true
