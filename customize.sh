#!/system/bin/sh

SKIPUNZIP=0

[ -d "$MODPATH/system" ] || abort "! Module payload is incomplete"

find "$MODPATH/system" -type f -name '*.apk' -exec touch {} \; || true

label_tree() {
  SOURCE=$1
  REFERENCE=$2
  [ -d "$SOURCE" ] || return 0
  [ -e "$REFERENCE" ] || return 0
  find "$SOURCE" -print | while IFS= read -r ENTRY; do
    RELATIVE=${ENTRY#"$SOURCE"}
    LABEL_FROM=$REFERENCE$RELATIVE
    while [ ! -e "$LABEL_FROM" ] && [ "$LABEL_FROM" != "/" ] && [ -n "$LABEL_FROM" ]; do
      NEXT_LABEL=${LABEL_FROM%/*}
      [ -n "$NEXT_LABEL" ] || NEXT_LABEL=/
      [ "$NEXT_LABEL" = "$LABEL_FROM" ] && break
      LABEL_FROM=$NEXT_LABEL
    done
    [ -e "$LABEL_FROM" ] && chcon --reference="$LABEL_FROM" "$ENTRY" 2>/dev/null || true
  done
}

SRC=/system/cameradata/camera-feature.xml
DST=$MODPATH/system/cameradata
[ -f "$SRC" ] || abort "! not found $SRC"
mkdir -p "$DST"
cp "$SRC" "$DST/camera-feature.xml"
sed -i -E '/name="SUPPORT_MOTION_PHOTO"/ s/value="[^"]*"/value="true"/' "$DST/camera-feature.xml"
if grep 'name="SUPPORT_MOTION_PHOTO"' "$DST/camera-feature.xml" | grep -q 'value="true"'; then
  ui_print "- SUPPORT_MOTION_PHOTO = true"
else
  abort "! Fail SUPPORT_MOTION_PHOTO (not find ?)"
fi
set_perm_recursive "$MODPATH/system/cameradata" 0 0 0755 0644
ui_print "- Done - Delete Data Camera app before install."
ui_print "- Patching..."
if sh "$MODPATH/gen-floating-feature.sh" "$MODPATH"; then
  ui_print "- Done"
else
  ui_print "! Fail "
fi

set_perm_recursive "$MODPATH/system" 0 0 0755 0644

label_tree "$MODPATH/system" /system
label_tree "$MODPATH/system/vendor" /vendor

touch "$MODPATH/.restore-port-packages"
ui_print "- Done"
