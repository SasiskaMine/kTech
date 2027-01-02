#!/bin/sh
set -eu

fail() {
    printf 'Ошибка: %s\n' "$1" >&2
    exit 1
}

[ "$(uname -s)" = Darwin ] || fail 'Установщик предназначен для macOS.'
arch=$(uname -m)
if [ "$(sysctl -in sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then
    arch=arm64
fi

repo=https://github.com/SasiskaMine/kTech
bin="$HOME/.local/bin"
cK= cTech= cTm= reset=
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    cK=$(printf '\033[1;32m')
    cTech=$(printf '\033[1;36m')
    cTm=$(printf '\033[90m')
    reset=$(printf '\033[0m')
fi
cat <<LOGO

  ${cK}| | / /${reset}  ${cTech}_________               _     ${cTm}____ ___  __${reset}
  ${cK}| |/ /${reset}   ${cTech}|___   ___|            | |   ${cTm}|_   _|  \\/  |${reset}
  ${cK}|   /${reset}        ${cTech}| |      ___   ___ | |__   ${cTm}| | | |\\/| |${reset}
  ${cK}| |\\ \\${reset}       ${cTech}| |     / _ \\ / __ | '_ \\  ${cTm}| | | |  | |${reset}
  ${cK}| | \\ \\${reset}      ${cTech}| |    |  __/ |(__ | | | | ${cTm}|_| |_|  |_|${reset}
  ${cK}|_|  \\_\\${reset}     ${cTech}|_|     \\___| \\___ |_| |_|${reset}
                        ${cK}Kiwi${reset}${cTech}Project${reset}

LOGO
printf 'Установка kTech • macOS (%s)\n' "$arch"
while :; do
    echo '1. Собрать из исходников через Bun'
    if [ "$arch" = x86_64 ]; then
        echo '2. Скачать последний релиз с GitHub (Intel)'
    fi
    printf '3. Выйти\nВаш выбор: '
    IFS= read -r choice || exit 1
    case "$choice" in
        1)
            command -v bun >/dev/null || fail 'Установите Bun с https://bun.sh и повторите запуск.'
            break ;;
        2)
            if [ "$arch" != x86_64 ]; then
                echo 'Готовая версия доступна только для Intel. Выберите сборку из исходников.'
                continue
            fi
            break ;;
        3) exit 0 ;;
        *) echo 'Выберите пункт из меню.' ;;
    esac
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

if [ "$choice" = 1 ]; then
    root=$(CDPATH='' cd "$(dirname "$0")" && pwd)
    if [ ! -f "$root/index.ts" ] || [ ! -f "$root/bun.lock" ] || ! grep -Eq '"name"[[:space:]]*:[[:space:]]*"kiwiprojecttech"' "$root/package.json" 2>/dev/null; then
        echo 'Загрузка исходников kTech из ветки main…'
        git clone --depth 1 --branch main "$repo.git" "$tmp/source"
        root="$tmp/source"
    fi
    echo 'Сборка kTech…'
    (cd "$root" && bun install --frozen-lockfile && bun run compile)
    binary="$root/dist/ktech"
else
    binary="$tmp/ktech"
    echo 'Поиск последнего релиза kTech…'
    curl -fsSL --retry 2 --retry-all-errors https://api.github.com/repos/SasiskaMine/kTech/releases/latest -o "$tmp/release.json"
    field() {
        plutil -extract "$1" raw -o - "$tmp/release.json"
    }
    i=0
    while name=$(field "assets.$i.name" 2>/dev/null); do
        [ "$name" = ktech ] && break
        i=$((i + 1))
    done
    [ "$name" = ktech ] || fail 'В последнем релизе нет файла ktech.'
    url=$(field "assets.$i.browser_download_url")
    case "$url" in
        "$repo"/releases/download/*/ktech) ;;
        *) fail 'Неожиданная ссылка на файл релиза.' ;;
    esac
    digest=$(field "assets.$i.digest") || fail 'Нет контрольной суммы релиза.'
    printf '%s\n' "$digest" | grep -Eq '^sha256:[a-f0-9]{64}$' || fail 'Нет SHA-256.'
    sha256=${digest#sha256:}
    printf 'Загрузка kTech %s…\n' "$(field tag_name)"
    curl -fL --retry 2 --retry-all-errors "$url" -o "$binary"
    (cd "$tmp" && printf '%s  ktech\n' "$sha256" | LC_ALL=C shasum -a 256 -c -) ||
        fail 'Не совпала контрольная сумма загруженного файла.'
fi

mkdir -p "$bin"
[ ! -d "$bin/ktech" ] || fail "$bin/ktech уже существует как каталог."
install -m 755 "$binary" "$bin/ktech"
printf 'Готово! Установлено в %s/ktech\n' "$bin"
case ":$PATH:" in
    *":$bin:"*) echo 'Запустите ktech' ;;
    *)
        line='export PATH="$HOME/.local/bin:$PATH"'
        case "${SHELL:-}" in
            */zsh) profile="${ZDOTDIR:-$HOME}/.zshrc" ;;
            */bash)
                profile="$HOME/.bash_profile"
                if [ ! -f "$profile" ]; then
                    for file in "$HOME/.bash_login" "$HOME/.profile"; do
                        if [ -f "$file" ]; then profile=$file; break; fi
                    done
                fi ;;
            *) echo "Добавьте в настройки оболочки: $line"; exit 0 ;;
        esac
        if ! grep -Fqx "$line" "$profile" 2>/dev/null; then
            printf '\n%s\n' "$line" >> "$profile"
        fi
        echo 'Откройте новое окно терминала и введите ktech.'
        echo 'Для запуска прямо сейчас выполните:'
        echo "$line && ktech" ;;
esac
