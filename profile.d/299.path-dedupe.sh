# remove empty and repeated $PATH entries, keeping the first of each
# (keep this after every file that changes $PATH)
_path_new=""
IFS=: read -ra _path_dirs <<< "$PATH"
for _dir in "${_path_dirs[@]}" ; do
    [ -n "$_dir" ] || continue
    case ":$_path_new:" in
        *":$_dir:"*) ;;
        *) _path_new="${_path_new:+$_path_new:}$_dir" ;;
    esac
done
PATH="$_path_new"
unset _path_new _path_dirs _dir
