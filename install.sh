#!/system/bin/sh

ui_print "- Installing ZhangPython"

unzip -o "$ZIPFILE" -x 'META-INF/*' -d $MODPATH >/dev/null

if [ -f "$MODPATH/Python.zip" ]; then
    ui_print "- Python runtime package detected"
else
    ui_print "! Python.zip missing"
fi

set_perm_recursive "$MODPATH" 0 0 0755 0755

ui_print "- Installation complete"