#!/usr/bin/env bash

set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: ./scripts/enre.sh <build|run> <java|cpp|ts> [analyzer args...]" >&2
  exit 1
fi

action="$1"
language="$2"
shift 2

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

get_java_jar() {
  local target_dir="$repo_root/analyzers/java/target"
  local bundled_dir="$repo_root/analyzers/java/jar"

  if [[ -d "$target_dir" ]]; then
    find "$target_dir" -maxdepth 1 -type f -name '*jar-with-dependencies.jar' | sort -V | tail -n 1
    return
  fi

  if [[ -d "$bundled_dir" ]]; then
    find "$bundled_dir" -maxdepth 1 -type f -name 'enre_java*.jar' | sort -V | tail -n 1
    return
  fi
}

get_cpp_jar() {
  local target_dir="$repo_root/analyzers/cpp/target"
  if [[ -d "$target_dir" ]]; then
    find "$target_dir" -maxdepth 1 -type f -name '*jar-with-dependencies.jar' | sort -V | tail -n 1
  fi
}

case "$action" in
  build)
    case "$language" in
      java)
        mvn -f "$repo_root/analyzers/java/pom.xml" clean package assembly:single -DskipTests
        ;;
      cpp)
        mvn -f "$repo_root/analyzers/cpp/pom.xml" clean package assembly:single -DskipTests
        ;;
      ts)
        (
          cd "$repo_root/analyzers/ts"
          npm install
          npm run build
        )
        ;;
      *)
        echo "Unsupported language: $language" >&2
        exit 1
        ;;
    esac
    ;;
  run)
    case "$language" in
      java)
        java_jar="$(get_java_jar)"
        if [[ -z "${java_jar:-}" ]]; then
          echo "No runnable Java jar found. Build it first with './scripts/enre.sh build java'." >&2
          exit 1
        fi
        java -jar "$java_jar" "$@"
        ;;
      cpp)
        cpp_jar="$(get_cpp_jar)"
        if [[ -z "${cpp_jar:-}" ]]; then
          echo "No runnable Cpp jar found under analyzers/cpp/target. Build it first with './scripts/enre.sh build cpp'." >&2
          exit 1
        fi
        java -jar "$cpp_jar" "$@"
        ;;
      ts)
        ts_root="$repo_root/analyzers/ts"
        ts_cli="$ts_root/packages/enre-cli/lib/index.js"
        if [[ ! -f "$ts_cli" ]]; then
          echo "TypeScript CLI build output is missing. Build it first with './scripts/enre.sh build ts'." >&2
          exit 1
        fi
        (
          cd "$ts_root"
          node --experimental-specifier-resolution=node "$ts_cli" "$@"
        )
        ;;
      *)
        echo "Unsupported language: $language" >&2
        exit 1
        ;;
    esac
    ;;
  *)
    echo "Unsupported action: $action" >&2
    exit 1
    ;;
esac
