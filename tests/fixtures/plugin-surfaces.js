.pragma library

var cases = [
    [{}, ["bar"], ""],
    [{"surfaces": ["launcher"]}, ["launcher"], ""],
    [{"surfaces": ["bar", "launcher"]}, ["bar", "launcher"], ""],
    [{"surfaces": []}, null, "invalid surfaces"],
    [{"surfaces": ["bar", "bar"]}, null, "invalid surfaces"],
    [{"surfaces": ["menu"]}, null, "invalid surfaces"],
    [{"surfaces": "bar"}, null, "invalid surfaces"],
    [{"surfaces": ["bar", "launcher", "x"]}, null, "invalid surfaces"],
    [{"surfaces": [1]}, null, "invalid surfaces"],
    [{"surfaces": null}, null, "invalid surfaces"],
    [{"kind": "qml", "surfaces": ["launcher"]}, ["launcher"], ""],
    [{"kind": "qml", "surfaces": ["bar", "launcher", "widgets"]}, ["bar", "launcher", "widgets"], ""],
    [{"surfaces": ["widgets"]}, null, "invalid surfaces"],
    [{"surfaces": ["bar", "widgets"]}, null, "invalid surfaces"],
    [{"surfaces": ["launcher", "widgets"]}, null, "invalid surfaces"],
    [{"surfaces": ["bar", "launcher", "widgets"]}, null, "invalid surfaces"],
    [{"surfaces": ["launcher"], "refreshSeconds": null}, null, "invalid refresh"],
    [{"surfaces": ["launcher"], "background": false}, null, "invalid background"],
    [{"surfaces": ["bar", "launcher"], "refreshSeconds": 30, "background": true}, ["bar", "launcher"], ""]
];
