# SketchNoZip

[Sketch](https://www.sketch.com) stores its documents as a [ZIP archive of JSON and image files](https://developer.sketch.com/file-format/).

Due to the zipping stage, [git](https://git-scm.com) cannot efficiently store changes to the underlying JSON data. It's also not possible to `git ignore` the images inside of the `previews` directory. Ultimately, these issues inflate the size of the repository.

One approach to this problem is to write a custom [clean/smudge filters](https://git-scm.com/book/ms/v2/Customizing-Git-Git-Attributes) to unzip the `.sketch` file on `commit` and re-zip it on `checkout`. I dislike this approach as it requires configuration for each repository. I also dislike the idea of a data-centric operation like `checkout` performing shell script execution.

Fortunately, at the time of this writing, Sketch provides a [plugin architecture](https://developer.sketch.com/plugins) which allows code to run directly inside the main process with no sandboxing. Thus, we can easily change the document loading/saving code to prevent the unzipping/zipping stages.

## Compatibility

This plug-in was designed for Sketch 2025.2. It likely works on newer and older versions. That said, I intend to use 2025.2 for the foreseeable future due to the redesign in later versions.


## How It Works

Sketch uses two classes to read and write zip files: `BCZipReader` and `BCZipWriter`. This plug-in introduces `NoZipReader` and `NoZipWriter`. These two classes operate directly on the file system rather than a zip archive.

The plugin loads `SketchNoZipBundle.bundle` at startup. This executes codes which modifies the following methods:

- -[BCJSONZippedDecoder copy]
- -[MSDocumentReader readerForDocumentAtURL:]
- -[MSDocumentWriter initWithFileURL:]
- -[MSDocumentWriter writeDocumentData:isAutosave:includePreview:error:]

`-readerForDocumentAtURL:` checks to see if the passed URL is a folder containing `document.json`. If so, it replaces the `BCZipReader` instance with a `NoZipReader`.

Likewise, `writeDocumentData:isAutosave:includePreview:error:` checks the document settings for `disableZip`. If present and true, it replaces the `BCZipWriter` instance with a `NoZipWriter`.

Sketch can use multiple `BCJSONZippedDecoder`/`BCZipReader` instances when opening a document. To work around this, we replace `-[BCJSONZippedDecoder copy]` to make a copy of the decoder but reuse the same `NoZipReader` instance.


## How To Install

- Download the latest version from [Releases](https://github.com/iccir/SketchNoZip/releases).
- Open `SketchNoZip.sketchplugin` in Sketch.


## How To Build

The `SketchNoZip.xcodeproj` project contains two targets: one for the native bundle and one for the Sketch plugin. Building the "SketchNoZip" target will build both and properly embed `SketchNoZip.bundle` inside of the `SketchNoZip.sketchplugin` plugin. 

By default, the native bundle will be ad-hoc code signed and only work on your local machine.

If "Archive" is selected rather than "Build", `Build/Archive.sh` will attempt to re-sign the native bundle and [notarize](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) it.


## License

To the extent possible, the files in this repository are [dedicated to the public domain](https://creativecommons.org/publicdomain/zero/1.0/).

`SPDX-License-Identifier: CC0-1.0`
