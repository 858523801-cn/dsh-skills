// Minimal AE script execution test
var out = new File($.getenv("TEMP") + "/ae-min-test.txt");
out.encoding = "UTF-8";
out.open("w");
out.write("ok " + new Date().toString() + " app=" + app.version);
out.close();

var res = new File($.getenv("TEMP") + "/ae-assistant-result.json");
res.encoding = "UTF-8";
res.open("w");
res.write('{"ok":true,"version":"' + app.version + '","project":"' + (app.project ? app.project.name : "none") + '"}');
res.close();
