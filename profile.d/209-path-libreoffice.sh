# add the libreoffice program directory to the path if it exists
# (globs the version-numbered /opt dir so upgrades don't need an edit here)
for _lo_dir in /opt/libreoffice*/program ; do
    if [ -d "$_lo_dir" ] ; then
        PATH="$PATH:$_lo_dir"
    fi
done
unset _lo_dir
