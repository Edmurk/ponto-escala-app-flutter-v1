# Ponto & Escala

Projeto acadêmico em Flutter para **Windows e Android**, com acesso direto ao **MySQL/MariaDB**.
O próprio aplicativo executa as consultas SQL; não existe API intermediária.

## Funcionalidades

| Área | Administrador | Funcionário |
|---|---|---|
| Acesso | Entrar e sair; sessão salva por até 12 horas | Entrar e sair; sessão salva por até 12 horas |
| Início | Resumo da equipe e atalhos de gestão | Jornada e registro de ponto |
| Histórico | Consultar os registros da equipe e filtrar por pessoa e tipo | Consultar seus registros e filtrar por tipo |
| Escalas | Consultar, criar e editar escalas; selecionar vários dias | Consultar suas escalas |
| Equipe | Cadastrar, editar, alterar senha e perfil e ativar/desativar usuários | Sem acesso |

As marcações seguem a sequência de entrada, início do intervalo, fim do intervalo e saída.
Também é permitida saída sem intervalo. Novos pontos recebem o horário UTC do banco e são exibidos no horário local.
As escalas incluem os horários de início, intervalo e fim, aceitam turnos noturnos e não podem se sobrepor para a mesma pessoa.
O cadastro em vários dias é uma transação: um conflito desfaz todo o lote.
As escalas informam horários previstos; não bloqueiam marcações fora do turno nem calculam atrasos ou folha de pagamento.

## Executar no VS Code — Windows

As extensões Dart e Flutter e o SDK já estão configurados neste computador.
Para outro computador, instale também o Visual Studio com as ferramentas de desenvolvimento de aplicativos desktop em C++ e o MySQL/XAMPP.

1. Abra a pasta raiz do projeto, que contém `pubspec.yaml`.
2. Na primeira execução ou após alterar dependências, abra **Terminal → Novo Terminal** e execute `flutter pub get`.
3. Confira os dados de conexão em `Credenciais/banco.local.json`.
4. Pressione **Ctrl+Shift+D** e selecione **Ponto & Escala — Windows com MySQL direto**.
5. Pressione **F5** e aguarde a janela do aplicativo.

A tarefa de preparação inicia o MySQL local, se necessário, verifica as tabelas, migra as senhas antigas para bcrypt e prepara os componentes do Windows.
Não é necessário iniciar servidor nem abrir o navegador.

### Atalhos

| Atalho | Ação |
|---|---|
| Ctrl+K e depois Ctrl+O | Abrir a pasta do projeto |
| Ctrl+Shift+D | Abrir Executar e Depurar |
| F5 | Iniciar a depuração ou continuar após uma pausa |
| Shift+F5 | Encerrar a execução |
| Ctrl+S | Salvar e, durante a depuração Flutter, normalmente atualizar a tela |
| Ctrl+F5 durante a depuração Flutter | Atualizar com Hot Reload |
| Ctrl+Shift+P | Abrir a paleta de comandos; procurar Flutter: Hot Restart para reiniciar o estado |
| Ctrl+Shift+M | Mostrar erros e avisos |
| Ctrl+P | Localizar um arquivo |
| F9 | Adicionar ou remover uma parada de depuração |

### Pelo terminal

Na raiz do projeto:

```powershell
powershell -ExecutionPolicy Bypass -File ferramentas/preparar_banco.ps1
flutter run -d windows --dart-define-from-file=Credenciais/banco.local.json
```

Neste computador, se `flutter` não estiver disponível no terminal, use o caminho completo:

```powershell
& 'C:\Flutter SDK\flutter\bin\flutter.bat' pub get
& 'C:\Flutter SDK\flutter\bin\flutter.bat' run -d windows --dart-define-from-file=Credenciais/banco.local.json
```

## Executar no Android

1. Inicie um emulador no **Device Manager** do Android Studio.
2. No VS Code, pressione **Ctrl+Shift+P**, execute **Flutter: Select Device** e selecione o emulador.
3. Em Executar e Depurar, selecione **Ponto & Escala — Android com MySQL direto** e pressione **F5**.

`Credenciais/banco.android.local.json` usa `10.0.2.2` para acessar o MySQL do computador pelo emulador.
Para celular físico, informe o endereço do computador na rede e configure o MySQL para aceitar essa conexão.
As operações dependem de conexão com o banco. A versão atual não inclui navegador nem iOS.

## Acessos e configuração

A lista inicial de contas está em `Credenciais/acessos-locais.txt`. As três contas locais foram criadas com a senha `1234`.
Para alterar uma senha, entre como administrador, abra **Equipe** e clique no botão de cadeado
ao lado do usuário. Informe e confirme a nova senha e clique em **Salvar senha**.
O administrador pode alterar a própria senha ou a de outra conta. A lista inicial de acessos
não é atualizada automaticamente após uma alteração. A senha anterior deixa de permitir novos logins;
as sessões já abertas continuam seguindo o prazo de até 12 horas.
Existem dois perfis: `administrador` e `funcionario`; a conta de gerente tem perfil de funcionário.
As senhas da aplicação são armazenadas como **hash bcrypt**, com salt aleatório por senha e custo 12,
no campo `usuarios.senha`. No login, a consulta busca a conta pelo e-mail e o aplicativo verifica
a senha digitada contra o hash; o hash não é incluído na sessão nem nas listas de usuários.
O cálculo ocorre em um isolate para não bloquear a interface. Senhas vazias ou maiores que
72 bytes em UTF-8 são recusadas, sem cortar caracteres nem remover espaços da senha.
Não há JWT. A sessão salva contém somente o identificador do usuário e a validade de até 12 horas.

### Migração das senhas antigas

A preparação executada antes do F5 converte automaticamente as senhas antigas para bcrypt,
em uma transação. A senha digitada para entrar continua a mesma. Executar novamente não altera
hashes já convertidos. O login não aceita senhas armazenadas em texto simples.

Para executar manualmente, na raiz do projeto:

```powershell
dart run ferramentas/migrar_senhas.dart
```

Também é possível informar outro arquivo de configuração como argumento.
Essa proteção é das senhas dos usuários do aplicativo; `BANCO_SENHA` continua sendo a credencial
de conexão com o MySQL. O acesso ao banco continua direto.

| Arquivo | Uso |
|---|---|
| `Credenciais/banco.local.json` | Conexão do aplicativo Windows e preparação local |
| `Credenciais/banco.android.local.json` | Conexão do emulador Android |
| `configuracao/banco.exemplo.json` | Modelo para configurar outra instalação |

Esses arquivos usam `BANCO_SERVIDOR`, `BANCO_PORTA`, `BANCO_USUARIO`, `BANCO_SENHA` e `BANCO_NOME`.
Os valores são fornecidos ao compilar ou executar com `--dart-define-from-file`; alterações exigem encerrar e iniciar novamente o aplicativo.
A pasta `Credenciais/` é local e ignorada pelo Git.

## Organização do projeto

```text
lib/
  main.dart                        Entrada, tema e seleção entre entrada e início
  controle_aplicativo.dart          Estado, sessão e ações solicitadas pelas telas
  regras_ponto.dart                 Sequência e nomes das marcações
  dados/
    banco_dados.dart                Consultas SQL e validações de negócio
    configuracao_banco.dart         Dados da conexão MySQL
  telas/
    tela_entrada.dart               Formulário de acesso
    tela_inicio.dart                Navegação e painéis por perfil
    tela_historico.dart             Pontos e filtros
    tela_escalas.dart               Consulta de escalas
    tela_edicao_escala.dart         Calendário e edição de horários
    tela_usuarios.dart              Cadastro e edição da equipe
    dialogo_alteracao_senha.dart    Alteração de senha pelo administrador
  utilitarios/
    data_hora.dart                 Conversão entre UTC e horário local
    senha_segura.dart              Geração e verificação de hashes bcrypt
assets/imagens/                     Logotipo utilizado nas telas
banco/                             Esquema e contas para banco novo
configuracao/                       Modelo de configuração da conexão
Credenciais/                        Acessos e configurações locais
ferramentas/                        Preparação do MySQL, migração de senhas e componentes Windows
android/                            Arquivos da plataforma Android
windows/                            Arquivos da plataforma Windows
test/                               Testes de regras, sessão e banco isolado
.vscode/                            Configurações de execução e preparação
.github/workflows/                  Verificação automática
VALIDACAO.md                        Resultados e limites da validação
```

Todas as dependências declaradas no `pubspec.yaml` são utilizadas.
Nomes obrigatórios do Dart, Flutter e bibliotecas, como `build`, `State` e `Text`, mantêm a grafia original.

## Diagrama de classes

Visão das classes principais. Os componentes privados de apresentação e as demais telas foram omitidos para facilitar a leitura.
`usuarios`, `pontos` e `escalas` são tabelas; no código, seus registros são mapas e listas, sem classes de entidade próprias.

```mermaid
classDiagram
    direction TB
    class AplicativoPonto
    class TelaEntrada
    class TelaInicio
    class ControleAplicativo {
        +entrar(email, senha)
        +sair()
        +atualizarDados()
        +registrarPonto(tipo)
        +salvarUsuario(dados, id)
        +alterarSenhaUsuario(usuarioId, novaSenha)
        +salvarEscala(dados, id)
        +salvarEscalasEmLote(dados)
    }
    class EstadoAplicativo {
        +bool carregando
        +bool ocupado
        +Map sessao
        +List usuarios
        +List pontos
        +List escalas
        +String erro
        +copiar()
    }
    class BancoDados {
        +conectar()
        +entrar(email, senha)
        +restaurarUsuario(id)
        +listarUsuarios(usuarioAtualId)
        +listarPontos(usuarioAtualId)
        +listarEscalas(usuarioAtualId)
        +registrarPonto(usuarioAtualId, tipo)
        +salvarUsuario(usuarioAtualId, dados, id)
        +alterarSenhaUsuario(usuarioAtualId, usuarioId, novaSenha)
        +salvarEscala(usuarioAtualId, dados, id)
        +salvarEscalasEmLote(usuarioAtualId, dados)
    }
    class ConfiguracaoBanco {
        +String servidor
        +int porta
        +String usuario
        +String senha
        +String nome
    }
    class DataHora {
        +doBanco(valor)
        +paraBanco(local)
        +chaveDia(data)
    }
    class SenhaSegura {
        +gerar(senha)
        +conferir(senha, hash)
        +ehHash(valor)
    }
    class SharedPreferences {
        <<biblioteca>>
    }
    AplicativoPonto --> TelaEntrada : sem sessao
    AplicativoPonto --> TelaInicio : com sessao
    AplicativoPonto ..> EstadoAplicativo : observa
    TelaEntrada ..> ControleAplicativo : solicita acesso
    TelaInicio ..> ControleAplicativo : solicita acoes
    ControleAplicativo --> EstadoAplicativo : atualiza
    ControleAplicativo --> BancoDados : consulta e grava
    ControleAplicativo ..> SharedPreferences : salva e restaura sessao
    ControleAplicativo ..> DataHora : interpreta horarios
    BancoDados --> ConfiguracaoBanco : utiliza
    BancoDados ..> SenhaSegura : gera e confere hashes
```

## Diagrama do fluxo de dados

```mermaid
flowchart TB
    Pessoa([Pessoa usando o aplicativo]) --> Entrada[Tela de entrada]
    Entrada -->|E-mail e senha| Controle[ControleAplicativo]
    Preferencias[(Sessao local: ID e validade)] <-->|Salvar, restaurar ou sair| Controle
    Controle <-->|Chamadas diretas e resultados| Banco[BancoDados: consultas e validacoes de perfil]
    Configuracao[ConfiguracaoBanco] --> Banco
    Banco <-->|SQL direto e resultados| MySQL[(MySQL / MariaDB)]
    Regras[Sequencia do ponto e horarios das escalas] -.-> Banco
    MySQL --- Usuarios[usuarios]
    MySQL --- Pontos[pontos]
    MySQL --- Escalas[escalas]
    Controle -->|Dados ou mensagem de erro| Estado[EstadoAplicativo]
    Estado -->|Riverpod atualiza a interface| Telas[Telas do aplicativo]
    Telas -->|Acoes da pessoa| Controle
    Telas --> Perfil{Perfil conectado}
    Perfil -->|Administrador| Gestao[Resumo da equipe, historico geral, usuarios e escalas]
    Perfil -->|Funcionario| Jornada[Registrar ponto, consultar seus pontos e escalas]
```

A interface não envia requisições HTTP. O acesso ao banco e as verificações de perfil ficam em `BancoDados`.
Os registros consultados retornam como mapas e listas, atualizam `EstadoAplicativo` e são apresentados pelas telas.

## Preparar um banco novo

1. Execute `banco/esquema.sql` para criar a estrutura de `ponto_enxuto`.
2. Em uma instalação de demonstração nova, execute `banco/dados_exemplo.sql` para criar as três contas.
3. Crie uma conta MySQL com SELECT, INSERT e UPDATE nesse banco.
4. Copie `configuracao/banco.exemplo.json` para os arquivos locais de Windows e Android e preencha a conexão.

O banco deste computador já está preparado. Não execute os dados de exemplo novamente sobre as contas existentes.

## Testes e verificação

```powershell
flutter analyze lib test --no-fatal-infos
flutter test
```

A integração exige o banco separado `ponto_escala_teste`, criado com o conteúdo de `banco/esquema.sql`
substituindo somente `ponto_enxuto` por `ponto_escala_teste`.

```powershell
$env:TESTAR_MYSQL = 'true'
flutter test
```

Se necessário, configure `BANCO_TESTE_SERVIDOR`, `BANCO_TESTE_PORTA`, `BANCO_TESTE_USUARIO` e `BANCO_TESTE_SENHA`.
Os testes de integração usam apenas o banco de testes. Sem `TESTAR_MYSQL=true`, eles são ignorados e os demais testes continuam disponíveis.
Consulte `VALIDACAO.md` para os resultados e os limites das verificações.

## Limpeza e cópias locais

A pasta ativa mantém as plataformas Windows e Android. Foram retirados os arquivos de iOS, as referências visuais não utilizadas,
os metadados locais do IntelliJ e Android Studio e os resíduos da antiga execução web e da API.
A migração para português, já executada, também saiu da pasta de instalação do banco.

O material retirado está preservado em `backups/limpeza-2026-12-08/arquivos-retirados.zip`.
A versão anterior à simplificação e seu banco permanecem em `backups/antes-simplificacao-academica/`.
Essas cópias não participam da execução. Os executáveis Windows, o APK Android e os dados locais foram mantidos.
