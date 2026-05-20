const UI       = require("sketch/ui");
const Settings = require("sketch/settings");

this["ChangeDocumentFormat"] = function(context)
{
    let command = context.command;
    if (!command) return;

    let document = context.document;
    if (!document) return;

    let title = "Save document as:";
    let standardChoice = "Zipped file (Sketch default)";
    let noZipChoice = "Folder without zip compression";

    let disableZip = Settings.documentSettingForKey(document, "disableZip");

    let inputOptions = {
        type: UI.INPUT_TYPE.selection,
        possibleValues: [ standardChoice, noZipChoice ],
        initialValue: disableZip ? noZipChoice : standardChoice
    };

    UI.getInputFromUser(title, inputOptions, (err, value) => {
        if (err) return;
        Settings.setDocumentSettingForKey(document, "disableZip", value == noZipChoice);
    })
}



this["HandleStartup"] = function(context)
{
    // context.scriptURL is ".../Contents/Sketch/plugin.js"
    let bundleURL = context.scriptURL
        .URLByDeletingLastPathComponent()
        .URLByDeletingLastPathComponent()
        .URLByAppendingPathComponent("Resources")
        .URLByAppendingPathComponent("SketchNoZip.bundle");

    NSBundle.bundleWithURL(bundleURL).load();
}


