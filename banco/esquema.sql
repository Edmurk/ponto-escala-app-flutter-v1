-- Execute somente para criar um banco novo. Não apaga bancos existentes.
CREATE DATABASE IF NOT EXISTS ponto_enxuto CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE ponto_enxuto;

CREATE TABLE usuarios (
  id CHAR(36) PRIMARY KEY,
  nome VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  senha VARCHAR(255) NOT NULL COMMENT 'Hash bcrypt; nunca a senha em texto simples',
  perfil ENUM('administrador','funcionario') NOT NULL DEFAULT 'funcionario',
  ativo BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE pontos (
  id CHAR(36) PRIMARY KEY,
  usuario_id CHAR(36) NOT NULL,
  tipo ENUM('entrada','inicio_intervalo','fim_intervalo','saida') NOT NULL,
  registrado_em DATETIME(6) NOT NULL,
  FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
  INDEX indice_usuario_horario (usuario_id,registrado_em)
);

CREATE TABLE escalas (
  id CHAR(36) PRIMARY KEY,
  usuario_id CHAR(36) NOT NULL,
  inicio DATETIME(6) NOT NULL,
  inicio_intervalo DATETIME(6),
  fim_intervalo DATETIME(6),
  fim DATETIME(6) NOT NULL,
  observacao VARCHAR(255) NOT NULL DEFAULT '',
  FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
  CHECK (fim > inicio),
  CHECK ((inicio_intervalo IS NULL AND fim_intervalo IS NULL) OR
    (inicio_intervalo IS NOT NULL AND fim_intervalo IS NOT NULL AND
     inicio_intervalo > inicio AND fim_intervalo > inicio_intervalo AND fim > fim_intervalo)),
  INDEX indice_usuario_inicio (usuario_id,inicio)
);
