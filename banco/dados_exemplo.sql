-- Somente para um banco novo de demonstração, depois de esquema.sql.
-- Senha de acesso das três contas: 1234. Armazenamento: hashes bcrypt com salts distintos.
USE ponto_enxuto;
INSERT INTO usuarios(id,nome,email,senha,perfil,ativo) VALUES
('administrador-local','Administrador','admin@pontoescala.com','$2a$12$jrokHXrPjXkPuQWnb7H/2OE8vNFy9XfIX0PrUE6A8PXRgXqtZNoJK','administrador',1),
('funcionario-local','Funcionário','funcionario@pontoescala.com','$2a$12$VafBr3j2QE/VthV8whiWr.48/96VGbHqjTLClogQ4qsf0smnwzCqK','funcionario',1),
('gerente-local','Gerente','gerente@pontoescala.com','$2a$12$1kFog4dmXP/TpIAykgwVD.MKRoezvgnfuenZkwn2WSEHkN94PWYre','funcionario',1);
