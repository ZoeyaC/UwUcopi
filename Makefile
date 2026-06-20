CONFIG  := release
BIN     := .build/$(CONFIG)/UwUcopi
APP     := .build/UwUcopi.app

.PHONY: build app run install clean test

build:
	swift build -c $(CONFIG) --arch arm64

app: build
	bash Scripts/build-app.sh $(CONFIG)

run: app
	open $(APP)

install: app
	rm -rf /Applications/UwUcopi.app
	cp -r $(APP) /Applications/UwUcopi.app
	@echo "✅ Installed to /Applications/UwUcopi.app"

clean:
	swift package clean
	rm -rf $(APP)

test:
	swift test -c debug --arch arm64
