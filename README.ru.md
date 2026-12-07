<div align="center">

# 🦊 forgejo-cli-skill

**Agent Skill, который учит AI-агентов работать с Forgejo через CLI `fj` — правильно, безопасно, без угадывания синтаксиса.**

[![Validate](https://github.com/erruqie/forgejo-cli-skill/actions/workflows/validate.yml/badge.svg)](https://github.com/erruqie/forgejo-cli-skill/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-compatible-8A2BE2)](https://agentskills.io/specification)
[![fj](https://img.shields.io/badge/forgejo--cli-v0.7.0-orange)](https://codeberg.org/forgejo-contrib/forgejo-cli)

[English](README.md) · Русский

</div>

---

## Установка

```bash
npx skills add erruqie/forgejo-cli-skill
```

CLI [`skills`](https://www.npmjs.com/package/skills) найдёт `skills/forgejo-cli` в репозитории и подключит его к обнаруженным агентам (Claude Code, Codex, OpenCode и другим клиентам Agent Skills). Флаги выбора агента и области: `npx skills add --help`; обновление: `npx skills update`.

<details>
<summary>Ручная установка</summary>

Скопируйте или залинкуйте папку `skills/forgejo-cli` (имя менять нельзя) в каталог скиллов агента:

| Агент | Для пользователя | Для проекта |
|---|---|---|
| Claude Code | `~/.claude/skills/forgejo-cli/` | `.claude/skills/forgejo-cli/` |
| Codex | `~/.agents/skills/forgejo-cli/` | `.agents/skills/forgejo-cli/` |
| OpenCode | `~/.config/opencode/skills/forgejo-cli/` | `.opencode/skills/forgejo-cli/` (читает также `.claude/` и `.agents/`) |

```bash
git clone https://github.com/erruqie/forgejo-cli-skill && cd forgejo-cli-skill
mkdir -p ~/.agents/skills && cp -R skills/forgejo-cli ~/.agents/skills/
chmod +x ~/.agents/skills/forgejo-cli/scripts/*.sh
```
</details>

**Требуется:** бинарник [`fj`](https://codeberg.org/forgejo-contrib/forgejo-cli) в `PATH` (документация проверена на **v0.7.0**), `git` и вход, который вы делаете сами: `fj -H ваш.forgejo.host auth login`.

## Зачем

У `fj` около 200 команд, нет JSON-вывода и много ловушек: `-R` — это *имя git-remote*, а не репозиторий, и для `pr`/`user`/`org` его нужно ставить **до** подкоманды; remote на GitHub молча превращается в кривой запрос к Forgejo (`410 Gone`); номер PR без указания **угадывается по ветке**; `pr merge` ничего не спрашивает и не проверяет; milestone ищется по подстроке; код выхода `0` часто ничего не значит. Агенты, которые угадывают, ошибаются.

Skill даёт проверенный синтаксис, алгоритм выбора цели и правила безопасности. Он собран по установленному бинарнику, `--help`, исходникам v0.7.0 и read-only запускам на реальных серверах.

## Что умеет агент с этим skill

| Область | Что покрыто |
|---|---|
| Репозитории | просмотр, создание, fork, migrate, правка, labels, units, clone, star/watch, удаление с подтверждением |
| Issues | поиск, просмотр, создание (шаблоны), правка, комментарии, assign, закрытие, зависимости, milestones |
| Pull requests | поиск, просмотр (files/diff/commits), CI и mergeability, создание (в т.ч. fork → upstream, AGit), checkout, запрос ревью, merge с проверками |
| Релизы и теги | create/edit/delete, assets, теги на сервере |
| Actions | запуски, dispatch, variables, secrets (с правилами для секретов) |
| Wiki · Users · Orgs | чтение/clone wiki, профиль, SSH/GPG-ключи, организации, команды |
| Прочее | авторизация и несколько инстансов, `git` ↔ `fj`, разбор вывода, диагностика ошибок |

## Принципы

- **Явная цель.** Любая запись: `fj -H HOST … OWNER/REPO#N`. Автоопределение описано по исходникам, но для записи ему не доверяют.
- **Без интерактива.** Агент не открывает `$EDITOR` и не отвечает на prompt сам.
- **Уровни риска R0–R3**, подтверждение с названием точного объекта для разрушительных действий; секреты не попадают в argv, логи и чат; `keys.json` не читается.
- **Честные границы.** Перечислено, чего `fj` не умеет (формальное ревью PR, логи Actions, JSON) и какие баги v0.7.0 найдены в исходниках.

Структура, статусы проверки команд (VERIFIED / SOURCE-VERIFIED / HELP-VERIFIED / UNVERIFIED) и результаты аудита: [docs/AUDIT.md](docs/AUDIT.md), [docs/INSTALL.md](docs/INSTALL.md).

## Участие

PR приветствуются — особенно проверка пунктов `UNVERIFIED` и обновления под новые релизы `fj`. Перед отправкой: `python3 tools/validate.py`.

## Лицензия

[MIT](LICENSE). Проект не связан с Forgejo и авторами forgejo-cli.
