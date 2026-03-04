#!/bin/bash
set -e

: '
{
  "success" : true,
  "directory" : "/opt/e-SUS",
  "version" : "5.3.19",
  "production" : true,
  "customDatabase" : true,
  "databaseUrl" : "jdbc:postgresql://db:5432/esus",
  "databaseUsername" : "postgres",
  "databasePassword" : "pass",
  "jreVersion" : "17.0.10-linux_x64",
  "jreDirectory" : "/opt/e-SUS/jre/17.0.10-linux_x64",
  "webserverVersion" : "5.3.19",
  "webserverDirectory" : "/opt/e-SUS/webserver"
}
'

resolve_jar_file() {
  if [ -n "${JAR_FILENAME}" ] && [ -f "${JAR_FILENAME}" ]; then
    return
  fi

  local detected_jar
  detected_jar="$(ls -1 /var/www/html/*.jar 2>/dev/null | head -n 1 || true)"

  if [ -z "${detected_jar}" ]; then
    echo ">> Erro: nenhum .jar encontrado em /var/www/html."
    exit 1
  fi

  JAR_FILENAME="$(basename "${detected_jar}")"
  export JAR_FILENAME
  echo ">> JAR_FILENAME não informado/encontrado. Usando automaticamente: ${JAR_FILENAME}"
}

wait_for_postgres() {
  local host="${POSTGRES_HOST:-db}"
  local port="${POSTGRES_PORT:-5432}"
  local user="${POSTGRES_USER:-postgres}"
  local db="${POSTGRES_DB:-esus}"
  local retries="${DB_WAIT_RETRIES:-30}"

  export PGPASSWORD="${POSTGRES_PASS:-pass}"

  echo ">> Aguardando PostgreSQL em ${host}:${port}/${db}..."
  while [ "${retries}" -gt 0 ]; do
    if pg_isready -h "${host}" -p "${port}" -U "${user}" -d "${db}" >/dev/null 2>&1; then
      echo ">> PostgreSQL disponível."
      unset PGPASSWORD
      return 0
    fi
    retries=$((retries - 1))
    sleep 2
  done

  echo ">> Erro: PostgreSQL não ficou disponível no tempo esperado."
  unset PGPASSWORD
  exit 1
}

fix_standalone_java_opts_order() {
  local script_path="/opt/e-SUS/webserver/standalone.sh"

  if [ ! -f "${script_path}" ]; then
    return 0
  fi

  # O script do PEC pode vir com "-jar $JAVA_OPTS", o que faz a JVM ignorar as flags de memória.
  if grep -q '^\$JAVA_HOME/bin/java -jar \$JAVA_OPTS \$BUNDLE_HOME/pec-bundle\.jar$' "${script_path}"; then
    sed -i 's|^\$JAVA_HOME/bin/java -jar \$JAVA_OPTS \$BUNDLE_HOME/pec-bundle\.jar$|$JAVA_HOME/bin/java $JAVA_OPTS -jar $BUNDLE_HOME/pec-bundle.jar|' "${script_path}"
    echo ">> standalone.sh corrigido para aplicar JAVA_OPTS antes de -jar."
  fi
}

resolve_jar_file
wait_for_postgres

# Verifica se o sistema já foi instalado pela conferência da existência de um arquivo /etc/pec.config, caso não exista, instalar
if [ ! -f /etc/pec.config ]; then
    echo ">> Sistema ainda não foi instalado. Instalando..."
    echo ">> Gerando certificado com CertMgr e instalando o sistema..."
    chmod +x ./install.sh
    ./install.sh
fi

# Verifica existe um /etc/pec.config e se a instalação está em sucesso, caso sim, não instala. a estrutura do pec.config no início do arquivo
if [ -f "/etc/pec.config" ]; then
  # Lê o conteúdo do arquivo /etc/pec.config
  config=$(cat /etc/pec.config)
  
  # Verifica se a instalação foi bem-sucedida
  # Se a instalação foi bem-sucedida, o campo "success" deve ser true
  if echo "$config" | grep -q "\"success\" : true"; then
    fix_standalone_java_opts_order
    # Inicie a aplicação principal
    echo ">> Iniciando aplicação principal..."
    exec /opt/e-SUS/webserver/standalone.sh
  else
    # Se a instalação não foi bem-sucedida, exiba uma mensagem de erro
    echo ">> Erro: Instalação não foi bem-sucedida."
    echo ">> Tentando reinstalar sistema..."
    chmod +x ./install.sh
    ./install.sh
    exit 1
  fi
fi

fix_standalone_java_opts_order
echo ">> Iniciando aplicação principal..."
exec /opt/e-SUS/webserver/standalone.sh