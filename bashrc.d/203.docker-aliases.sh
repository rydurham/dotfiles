alias dc='docker compose'
alias dce='docker compose exec'
alias dcr='docker compose run --rm'

# Use the project's own sail script if it has one, otherwise Laravel's
sail() {
    if [ -f sail ]; then
        sh sail "$@"
    else
        sh vendor/bin/sail "$@"
    fi
}

php8.4() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        -v "$(pwd):/var/www" \
        -w /var/www \
        stagerightlabs/php-test-runner:8.4 /bin/sh -c "${*:-sh}"
}

php8.5() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        -v "$(pwd):/var/www" \
        -w /var/www \
        stagerightlabs/php-test-runner:8.5 /bin/sh -c "${*:-sh}"
}

php8.6() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        -v "$(pwd):/var/www" \
        -w /var/www \
        stagerightlabs/php-test-runner:8.6 /bin/sh -c "${*:-sh}"
}

# Run a project's helper script from its root, defaulting to `ps`
project_run() {
    (cd "$1" || exit; cmd=$2; shift 2; "$cmd" "${@:-ps}")
}

[ -d ~/Workbench/stagerightlabs.com ] && alias srl='project_run ~/Workbench/stagerightlabs.com ./ops.sh'
[ -d ~/Workbench/firebrand/eoa ] && alias eoa='project_run ~/Workbench/firebrand/eoa ./ops.sh'
[ -d ~/Workbench/firebrand/eoa-vermeer ] && alias ver='project_run ~/Workbench/firebrand/eoa-vermeer ./ops.sh'
[ -d ~/Workbench/phylos/ops/phylosbio.test ] && alias ph='project_run ~/Workbench/phylos/ops/phylosbio.test ./ops.sh'
[ -d ~/Workbench/relay ] && alias relay='project_run ~/Workbench/relay ./ops.sh'
[ -d ~/Workbench/imintothisplace ] && alias abc='project_run ~/Workbench/imintothisplace vendor/bin/sail'
[ -d ~/Workbench/ryandurham.com ] && alias rcd='project_run ~/Workbench/ryandurham.com ./ops.sh'
[ -d ~/Workbench/homebase ] && alias hb='project_run ~/Workbench/homebase ./ops.sh'
