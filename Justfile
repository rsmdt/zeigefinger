app_name := "Zeigefinger"
bundle_id := "com.r16t.zeigefinger"
app := ".build/" + app_name + ".app"

[private]
default:
    @just --list

[doc("Build the release executable")]
build:
    swift build -c release

[doc("Assemble and ad-hoc sign Zeigefinger.app")]
app: build
    rm -rf {{app}}
    mkdir -p {{app}}/Contents/MacOS {{app}}/Contents/Resources
    cp "$(swift build -c release --show-bin-path)/{{app_name}}" {{app}}/Contents/MacOS/
    cp Resources/Info.plist {{app}}/Contents/
    codesign --force --options runtime --entitlements Resources/{{app_name}}.entitlements --sign - {{app}}

[doc("Build and launch Zeigefinger.app")]
run: app
    pkill -x {{app_name}} || true
    open {{app}}

[doc("Run unit tests")]
test:
    swift test

[doc("Verify the code signature of Zeigefinger.app")]
verify:
    codesign --verify --strict --verbose=2 {{app}}

[doc("Zip Zeigefinger.app for distribution as a CI artifact")]
zip: app
    ditto -c -k --keepParent {{app}} .build/{{app_name}}.zip

[doc("Reset all granted permissions for Zeigefinger")]
reset:
    tccutil reset All {{bundle_id}}
