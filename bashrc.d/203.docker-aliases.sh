alias dc='docker compose'
alias dce='docker compose exec'
alias dcr='docker compose run --rm'
alias sail='[ -f sail ] && sh sail || sh vendor/bin/sail'

node22() {
    docker run -it --rm -u 1000 -v $(pwd):/src node:22-alpine /bin/sh -c "cd /src; ${*:-sh}"
}

node20() {
    docker run -it --rm -u 1000 -v $(pwd):/src node:20-alpine /bin/sh -c "cd /src; ${*:-sh}"
}

php8.1() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        --network=dvbx \
        -v $(pwd):/var/www \
        -w /var/www \
        stagerightlabs/php-test-runner:8.1 /bin/sh -c "${*:-sh}"
}

php8.2() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        -v $(pwd):/var/www \
        -w /var/www \
        stagerightlabs/php-test-runner:8.2 /bin/sh -c "${*:-sh}"
}

php8.3() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        -v $(pwd):/var/www \
        -w /var/www \
        stagerightlabs/php-test-runner:8.3 /bin/sh -c "${*:-sh}"
}

php8.4() {
    docker run -it --rm \
        -u 1000 \
        -e COMPOSER_HOME=/home/www-data/.config/composer \
        -v $(pwd):/var/www \
        -w /var/www \
        stagerightlabs/php-test-runner:8.4 /bin/sh -c "${*:-sh}"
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
