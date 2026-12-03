# IPtProxy

Lyrebird/Obfs4proxy and Snowflake Pluggable Transports for iOS, MacOS and Android

[![Maven Central](https://img.shields.io/maven-central/v/com.netzarchitekten/IPtProxy.svg?label=Maven%20Central)](https://central.sonatype.com/artifact/com.netzarchitekten/IPtProxy)
[![Swift Package](https://img.shields.io/badge/SPM-Compatible-swift.svg?style=flat)](https://github.com/apple/swift-package-manager)
[![Version](https://img.shields.io/github/v/tag/tladesignz/IPtProxy.svg?style=flat)](https://github.com/tladesignz/IPtProxy/tags)
[![License](https://img.shields.io/github/license/tladesignz/IPtProxy?style=flat)](https://github.com/tladesignz/IPtProxy/blob/master/LICENSE)
[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20macOS%20%7C%20Android-lightgrey.svg?style=flat)](https://github.com/tladesignz/IPtProxy/blob/master/Package.swift)

| Transport | Version      |
|-----------|--------------|
| Lyrebird  | 0.10.1       |
| Snowflake | 2.15.4       |
| DNSTT     | 1.20260501.0 |

Lyrebird/Obfs4proxy as well as Snowflake and DNSTT Pluggable Transports are written in Go, which
is a little annoying to use on iOS and Android.
This project encapsulates all the machinations to make it work and provides an
easy-to-install binary including a wrapper around both.

Problems solved in particular are:

- One cannot compile `main` packages with `gomobile`. For all PTs, IPtProxy
  provides wrapper code to use them as libraries.
- All PTs are gathered under one roof here, since you cannot have two
  `gomobile` frameworks as dependencies. There are some common Go
  runtime functions exported, which would create a name clash.
- Free ports to be used are automatically found by this library and can be fetched
  by the consuming app after start.

## Caveat

IPtProxy is now provided with classes. You **should not** instantiate multiple objects of these classes!

Instead, instantiate `Controller` and/or `SnowflakeProxy` once, if you need them and keep a reference around.

It's good practice to have all the IPtProxy handling contained in one place, so you can store your references
there. If that is not feasible within your project, Swift provides the possibility to keep singleton references in an 
extension to their respective objects like so:

```swift
import IPtProxy

extension IPtProxyController {

    // See below how to get `ptDir`!
    var ptDir = ""

    // Set `ptDir` first, before accessing this the first time! 
    static let shared = {
		return IPtProxyController(ptDir, enableLogging: true, unsafeLogging: false, logLevel: "INFO", transportStopped: nil)
    }()
}

extension IPtProxySnowflakeProxy {

    static let shared = {
        let sp = IPtProxySnowflakeProxy()
        sp.capacity = 0
        sp.brokerUrl = "..."
        sp.relayUrl = "..."
        sp.stunServer = "..."
        sp.natProbeUrl = "..."
        sp.pollInterval = 60
        
        return sp
    }()
}
```

On Android, you might resort to a subclassed [`Application`](https://developer.android.com/reference/android/app/Application) 
object, if you already use one, or just any holder object: 

```kotlin
import IPtProxy.Controller
import IPtProxy.SnowflakeProxy

object Transports {

    // See below how to get `ptDir`, can use the File returned by a Context object's getCacheDir() method
    var ptDir = ""

    // save logs to the state dir
    val enableLogging = true

    // if true, disable the address scrubber
    val unsafeLogging = false

    val logLevel = "INFO"

    // Set `ptDir` first, before accessing this the first time!     
    val controller: Controller by lazy {
        Controller(ptDir, enableLogging, unsafeLogging, logLevel, object : IPtProxy.OnTransportEvents {
            override fun connected(name: String?) { }
            override fun error(name: String?, error: java.lang.Exception?) { }
            override fun stopped(name: String?, error: java.lang.Exception?) { }
        })
    }
    val snowflakeProxy: SnowflakeProxy by lazy {
        SnowflakeProxy().apply {
            capacity = 0L
            brokerUrl = "..."
            relayUrl = "..."
            stunServer = "..."
            natProbeUrl = "..."
            pollInterval = 60
            clientEvents = object : IPtProxy.SnowflakeClientEvents {
                override fun connected() { }
                override fun connectionFailed() { }
                override fun disconnected(country: String?) { }
                override fun natTypeUpdated(natType: String?) { }
                override fun stats(
                    connectionCount: Long,
                    failedConnectionCount: Long,
                    inboundBytes: Long,
                    outboundBytes: Long,
                    inboundUnit: String?,
                    outboundUnit: String?,
                    summaryInterval: Long
                ) { }
            }
        }
    }
}
```

## iOS/macOS

### Installation

IPtProxy is available through Swift Package Manager. To install
it, simply add this repository to the Xcode project.

### Getting Started

Before using IPtProxy you need to specify a place on disk for the transports 
to store their state information and log files.

**From version 2.0.0 onward, there's no default anymore!**
This is out of security concerns, esp. on Android.

You will need to provide `stateDir` *before* use of any transport:

```swift
let fm = FileManager.default

// Good choice for apps where IPtProxy runs inside an extension:

guard let ptDir = fm
    .containerURL(forSecurityApplicationGroupIdentifier: "group.com.example.app")? 
    .appendingPathComponent("pt_state")?
    .path
else {
    return
}

let ptc = IPtProxyController(ptDir, enableLogging: true, unsafeLogging: false, logLevel: "INFO", transportStopped: nil)

// For normal apps which run IPtProxy inline:

guard let ptDir = fm.urls(for: .documentDirectory, in: .userDomainMask)
    .first?
    .appendingPathComponent("pt_state")
    .path 
else {
    return
}

let ptc = IPtProxyController(ptDir, enableLogging: true, unsafeLogging: false, logLevel: "INFO", transportStopped: nil)
```

There's a companion library [IPtProxyUI](https://github.com/tladesignz/IPtProxyUI-ios)
which explains the use of IPtProxy and provides all the necessary UI and additional 
information to use this library in a Tor context. (Also for macOS, despite the name!)

For a headache-free start into the world of Tor on iOS and macOS, check out
the new [`TorManager` project](https://github.com/tladesignz/TorManager).


## Android 

### Installation

From version 1.9.0 onward, IPtProxy is available through 
[Maven Central](https://central.sonatype.com/artifact/com.netzarchitekten/IPtProxy). 
To install it, simply add the following line to your `build.gradle.kts` file:

```kts
implementation("com.netzarchitekten:IPtProxy:5.10.0")
```

#### Security Concerns:

Since it is relatively easy in the Java/Android ecosystem to inject malicious
packages into projects by leveraging the order of repositories and release malicious
versions of packages on repositories which come *before* the original one in the
search order, the only way to keep yourself safe is to explicitly define which 
packages should be loaded from which repository, when you use multiple repositories:

https://docs.gradle.org/5.1/userguide/declaring_repositories.html#sec::matching_repositories_to_dependencies


### Getting Started

If you are building a new Android application be sure to declare the `INTERNET` permission in your Android Manifest:

```xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="my.test.app">

    <uses-permission android:name="android.permission.INTERNET" />
    <!-- ..... -->

</manifest>
```

Before using IPtProxy you need to specify a place on disk for the transports
to store their state information and log files.

**From version 2.0.0 onward, there's no default anymore!**
This is out of security concerns, esp. on Android.

You will need to provide `stateDir` *before* the use of any transport.

`Context#getCacheDir()`, `Context#getFilesDir()` or `Context#getNoBackupFilesDir()` 
are good choices for this.

**Do not use a directory outside the app's private storage!**

```kt
import IPtProxy.Controller

val stateDir = applicationContext.cacheDir.path
val iptProxyController = Controller(stateDir, ...)
```


## Build

### Requirements

This repository contains a precompiled iOS and macOS version of IPtProxy.
If you want to compile it yourself, you'll need Go 1.24 as a prerequisite.

You will also need Xcode installed when compiling for iOS and (preferably) the
latest Android NDK when compiling for Android.

### iOS/macOS

Make sure Xcode and Xcode's command line tools are installed. Then run

```shell
rm -rf IPtProxy.xcframework* && ./build.sh
```

This will create an `IPtProxy.xcframework`, which you can directly drop in your app,
if you don't want to rely on SPM.

### Android

Make sure that `javac` is in your `$PATH`. If you do not have a JDK instance, 
on Debian systems you can install it with: 

```shell
apt install default-jdk 
````

If they aren't already, make sure the `$ANDROID_HOME` and `$ANDROID_NDK_HOME` 
environment variables are set:

```shell
export ANDROID_HOME=~/Android/Sdk
export ANDROID_NDK_HOME=$ANDROID_HOME/ndk/$NDK_VERSION

rm -rf IPtProxy.aar IPtProxy-sources.jar && ./build.sh android
```

This will create an `IPtProxy.aar` file, which you can directly drop in your app, 
if you don't want to rely on Maven Central.

### Dealing with Possible Android Build Errors 

#### - `unsupported setting GO386=387`

On certain CPU architectures `gobind` might fail with this error due to setting
a flag that is no longer supported by Go since version 1.16:

```
go tool compile: exit status 1
unsupported setting GO386=387. Consider using GO386=softfloat instead.
gomobile: go build -v -buildmode=c-shared -o=/tmp/gomobile-work-855414073/android/src/main/jniLibs/x86/libgojni.so ./gobind failed: exit status 1
```

If this is the case, you will need to set this flag to build IPtProxy:

```shell
export GO386=sse2
```

## Release

### Update go.mod

If `Lyrebird`, `Snowflake` or `DNSTT` was updated, you might need to update the dependencies:

```shell
./update.sh
```

A release commit needs the following:

### Append [CHANGELOG](CHANGELOG.md).

### Update IPtProxy and dependencies' version numbers and SHA hashes in 

  - [Package.swift](Package.swift)
  - [README](README.md)
  - [controller.go](IPtProxy.go/controller.go)

### Do fresh builds

```shell
rm -rf IPtProxy.xcframework* && ./build.sh
rm -f IPtProxy.aar IPtProxy-sources.jar && ./build-android.sh
```

### Tag and push changes 

```shell
git add .
git commit -m Release version <tag>.
git tag <tag>
git push
git push --tags
```

### SPM

- Go to https://github.com/tladesignz/IPtProxy/releases
- Create a new release.
- Add IPtProxy.xcframework.zip to the release.

### Maven Central

- Run `bundle.sh` like this:

```shell
./bundle.sh <version> [<GPG signing key ID>] 
```

If you don't define your signing key, the first available will be used.
If no keys, no signing will be done. Maven Central will reject unsigned artifacts.

To see your available keys, run this:

```shell
gpg --list-secret-keys
```

- Go to https://central.sonatype.com/publishing/namespaces.
- Push "Publish Component".
- Enter "com.netzarchitekten:IPtProxy:<version>" as the "Deployment Name".
- Choose bundle file and hit "Publish Component".

See also: https://gitlab.com/-/snippets/2482490


## Further reading

https://tordev.guardianproject.info


## Authors

- Benjamin Erhart, berhart@netzarchitekten.com
- Nathan Freitas
- [Annette](https://github.com/bitmold)
- cohosh

for the Guardian Project https://guardianproject.info


## License

IPtProxy is available under the MIT license. See the [LICENSE](LICENSE) file for more info.
