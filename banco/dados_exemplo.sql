-- Somente para um banco novo de demonstração, depois de esquema.sql.
USE ponto_enxuto;
INSERT INTO usuarios(id,nome,email,senha,perfil,ativo) VALUES
('administrador-local','Administrador','admin@pontoescala.com','1234','administrador',1),
('funcionario-local','Funcionário','funcionario@pontoescala.com','1234','funcionario',1),
('gerente-local','Gerente','gerente@pontoescala.com','1234','funcionario',1);
