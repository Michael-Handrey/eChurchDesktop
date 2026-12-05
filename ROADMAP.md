# eChurch Desktop — Roadmap

Funcionalidades planejadas e ainda não iniciadas. Para tarefas técnicas do backend, ver `TASKS.md` no projeto e-Church.

**Última atualização:** 2026-12-05

---

## Próximos passos (validação manual)

O código do login, da tela de usuários e do ajuste da janela está pronto e coberto por testes (`flutter analyze` limpo, 60 testes passando). A renovação de sessão durante o uso já foi conferida. Falta conferir no app aberto o que os testes não alcançam.

### 1. Validar a janela no app aberto

- splash, login e troca de senha abrem centralizados em 960×640 e não podem ser redimensionados, maximizados (nem por duplo clique na barra de título);
- o painel ocupa a área útil do monitor (sem cobrir a barra de tarefas) e não pode ser redimensionado, maximizado nem arrastado;
- no logout, a janela volta ao tamanho do login, centralizada;
- com o painel aberto, mudar a resolução, a escala ou a posição da barra de tarefas reajusta a janela à nova área útil.

### 2. Validar a redefinição de senha pelo administrador

Com a API local, entrar como administrador, abrir "Usuários" e:
- gerar uma senha provisória: o diálogo mostra a senha uma vez e permite copiar;
- definir uma senha escolhida: só libera quando atende às regras;
- entrar com o usuário redefinido: a troca de senha é exigida no primeiro acesso;
- uma sessão aberta antes do reset do usuário cai na próxima renovação.

### 3. Publicar (API 1.0.12 + app)

**Quando:** só na hora de subir para produção. O banco de produção continua com os nomes antigos até lá.

O jar em produção é de antes do Spring Boot 4, do Hibernate 7 e do banco em inglês. Antes de subir o jar novo, guardar cópia do jar, do `application.properties` do servidor e um dump do banco atual.

1. **Banco:** migrar o banco de produção para os nomes em inglês. Gerar um dump novo de produção (`dump.sql`), rodar `scripts/gen_dump_en.py dump.sql dump_en.sql` e restaurar. O `dump_en.sql` que está no projeto é antigo: restaurar ele perde o que foi cadastrado depois. A migração também cria as tabelas de sessão (`user_refresh_token`, `revoked_access_token`).
2. **`application.properties` do servidor** (menu de deploy do cPanel): tirar `PostgreSQL9Dialect`, `enable_lazy_load_no_trans` e as chaves que não existem mais; incluir `jwt.secret` (chave nova) e `echurch.credential.salt` (o mesmo valor de antes). Trocar `logging.file.max-size` por `logging.logback.rollingpolicy.max-file-size`.
3. **Jar:** subir o `eChurchIMDF.jar` 1.0.12; se não subir, o log lista o que falta.
4. **Administrador:** conferir que o usuário administrador está no grupo `ADMIN`, que dá a permissão `ROLE_ADMIN` (sem ela, o menu "Usuários" não aparece). No dump de produção, o login `ADMIN` só está em SECRETARIA e USUARIO, e o único administrador é o `rjmelo`: incluir o `ADMIN` no grupo `ADMIN`.
5. **App:** gerar o release com a URL da API em HTTPS, `flutter build windows --dart-define=BASE_URL=https://<servidor>/api` (o app recusa HTTP em release).

---

## Usuários e acesso

### Regras de acesso (decidido em 2026-11-20)

Os grupos funcionam como "cargos" e as permissões se **somam** (quem está em dois grupos tem o que os dois permitem). Cada permissão é conferida **na API** e no app (esconder ou desabilitar o que não pode), e entra junto com a tela que a usa. A primeira a aplicar tudo é a **tela de membros**.

| Grupo | Faz | Não pode |
|---|---|---|
| **Administrador** (`ROLE_ADMIN`) | Tudo, em todas as igrejas, mais usuários, grupos, permissões, senhas e configurações | — |
| **Secretaria** (`ROLE_SECRETARIA`) | Cadastrar, editar e desativar membros, crianças, ministérios e eventos; emitir credenciais e documentos; ver relatórios; **gerenciar e imprimir os pedidos de oração** | Usuários e configurações |
| **Usuário** (`ROLE_USER`, só consulta) | Ver membros (dados abaixo), eventos; registrar pedido de oração | Editar, excluir, emitir credenciais e documentos |

O que o **Usuário** vê de cada membro:

| Dado | Vê? |
|---|---|
| Nome, foto, ministério, situação | Sim |
| Telefone e e-mail | Sim (para contato) |
| Data de nascimento | Só dia e mês (aniversariantes) |
| Endereço | Não |
| CPF, RG | Não |
| Estado civil, filiação, histórico (batismo, entrada, saída) | Não |

**Ninguém exclui membros, nem o Administrador.** Desativa-se com um **motivo** (saiu da igreja, transferido para outra igreja, mudou de cidade, falecimento, cadastro duplicado, outro) e uma **descrição obrigatória**; o sistema grava quem desativou e quando. Reativar volta o membro para ativo (a justificativa anterior fica no log de auditoria). Já vale na API e na tela de membros (botões "Desativar" e "Reativar", só para Secretaria/Administrador).

**Acesso por igreja: "sede supervisiona".** O alcance depende da igreja **e** da permissão:

| Quem | Alcança |
|---|---|
| Administrador | Todas as igrejas |
| **Secretaria da sede** | A sede e as filiais |
| Secretaria de filial | Só a própria filial |
| Usuário (só consulta), da sede ou de filial | Só a própria igreja |

O que pode fazer em cada igreja alcançada vem dos grupos (ex.: secretaria da sede edita membros de qualquer filial).

- **Feito na API (2026-11-20):** a regra vale para a lista de igrejas, o seletor da barra superior e os endpoints de **membros e apelos** (ler e alterar). As permissões por grupo também já valem na API: só Secretaria/Administrador alteram, só o Administrador exclui, e quem só consulta recebe o membro com os dados reduzidos da tabela acima (SEC-12b e SEC-13 no TASKS do backend).
- **Feito na tela de membros (etapa 1, 2026-11-20):** lista da igreja escolhida no seletor (Ativos / Inativos / Todos, busca por nome, filtro por cargo, páginas de 20, cabeçalho fixo ao rolar), detalhes (completos para Secretaria/Administrador, reduzidos para quem só consulta), desativar com motivo e descrição, e reativar. Quem só consulta não vê os botões.
- **Busca rápida na barra superior (2026-11-21):** acha um membro pelo nome, telefone ou (Secretaria/Administrador) CPF, comparando só os dígitos, em todas as igrejas do alcance e em qualquer situação. Os resultados (até 8) aparecem numa lista abaixo do campo; clicar ou Enter abre a ficha sem sair da tela. Ctrl+K vai para o campo, Esc fecha. Quando existir a tela de **Crianças**, entram como outro grupo na mesma lista. A busca da tela de membros usa a mesma regra.
- **Feito (etapa 2, 2026-11-21):** cadastro e edição do membro (Secretaria/Administrador): página com índice das seções (✓ completa, ! com erro, ○ faltando obrigatório) e Cancelar/Salvar sempre visíveis. Seções: dados pessoais, documentos (CPF validado), família, endereço (CEP preenche rua, cidade e bairro; bairro e profissão novos cadastrados ali mesmo), contato, igreja (cargo, ministérios, batismo) e observações. Erros da API aparecem no campo certo. Pai e mãe continuam como texto. **Cônjuge como vínculo (2026-11-22):** o campo Cônjuge busca entre os membros (vínculo nos dois lados; o outro passa a casado se não estiver) ou usa só o nome, quando o cônjuge não é membro; "Desvincular" tira o vínculo e deixa o nome. Os casais já cadastrados são ligados pela tela **"Revisar cônjuges"** (Membros, só Secretaria/Administrador): confiança alta em lote, média e baixa um a um (vincular escolhendo o endereço, "não é este", buscar outro membro), e quem não tem sugestão (buscar membro ou "não é membro"). Regras em [docs/PESSOAS_E_FAMILIA.md](docs/PESSOAS_E_FAMILIA.md).
- **Pedido de oração:** o Usuário poder registrar depende do cadastro de pedidos de oração, que ainda não existe na API (FEAT-9 no TASKS).

### Igreja em uso (seletor da barra superior)

As telas de **Membros** e **Pedidos de Oração** já seguem a igreja escolhida. O seletor indica a **igreja em uso** (onde entram os registros novos, qual igreja o "marcar todos no vaso" atinge), por isso não tem a opção "todas" (decidido em 2026-11-21). Nas listas, quem alcança mais de uma igreja tem o botão **"Todas as igrejas"**: mostra as igrejas do alcance juntas, com a coluna Igreja; trocar o seletor volta para a igreja escolhida. Nos pedidos, com ele ligado não há "marcar todos no vaso" (é por igreja).

- **Painel inicial (layout de 2026-11-20):** cards de Membros, Crianças e Pedido de Oração com o número de cada área (membros ativos, crianças cadastradas, pedidos novos); painel **Aniversariantes** (de hoje, com a idade, e dos próximos 7 dias; membros e crianças) ao lado dos **Últimos Registros**; faixa "Juntos na missão" no fim. **Dados reais desde 2026-11-22** (FEAT-6), da igreja escolhida no seletor, buscados cada vez que a tela abre: membros ativos; crianças = as ativas do cadastro de Crianças e Adolescentes da igreja (desde 2026-11-26); pedidos de oração novos (quem só consulta: só os seus); aniversariantes ativos de hoje e dos próximos 7 dias (idade só para Secretaria/Administrador; até 10 anos aparece como "criança"); últimos 5 registros (membros cadastrados e pedidos de oração).

### Cadastro de usuário (feito em 2026-11-29)

- **Feito:** botão **"Novo usuário"** na tela Usuários (só **Administrador**; a API confere, `POST /api/v1/users`, FEAT-23 no TASKS): login, nome, igreja (a sede vem sugerida), membro ligado (opcional; escolher o membro preenche o nome) e pelo menos um grupo. A senha provisória é gerada ou definida (pela `PasswordPolicy`), aparece uma única vez para copiar, e o usuário troca no primeiro acesso, como na redefinição. O usuário nasce ativo.
- **Decidido:** o login não se repete, sem diferenciar maiúsculas (o login já era procurado assim); de 3 a 50 caracteres, só letras sem acento, números, ponto, hífen ou sublinhado. O login fica como foi digitado.
- **Editar login e nome (feito em 2026-11-29):** o botão "Acesso" virou **"Editar"** (login, nome, igreja, membro e grupos, num diálogo só). Trocar o login encerra as sessões abertas do usuário: ele entra de novo com o login novo e a mesma senha (o diálogo avisa). O login novo segue as regras do cadastro; o Administrador não troca o próprio login (o campo fica bloqueado), só o nome. Os registros antigos do log de auditoria continuam com o login antigo.
- **Membro desativado → usuário desativado (decidido e feito em 2026-11-29):** ao desativar um membro, os usuários ativos ligados a ele também são desativados e as sessões deles encerradas (o diálogo de desativar avisa). Exceção: quem está desativando não perde o próprio acesso (fica no log). Reativar o membro **não** reativa o usuário: o Administrador decide em Usuários.

### Grupos futuros

- **Tesouraria** (`ROLE_FINANCEIRO`): entra junto com o módulo **Financeiro**.
- **Pastoral** (`ROLE_PASTORAL`): entra junto com o módulo **Pastoral**.

---

## Igrejas (feito em 2026-11-29)

**Secretaria > Igrejas**, só para o **Administrador** (a API confere; FEAT-24 no TASKS). Decidido em 2026-11-29: só o Administrador edita (a Secretaria só vê as igrejas que alcança, como antes); a diretoria entra já; a igreja pode ser desativada.

- **Lista:** a sede primeiro, depois as filiais, ativas e desativadas (marcadas), com CNPJ, endereço, contato, presidente e quantos membros ativos e usuários cada uma tem.
- **Cadastro e edição** (página no lugar da lista, Cancelar/Salvar no topo): nome, razão social, CNPJ (dígitos conferidos, sem repetir entre as igrejas), abertura, alvará (início e fim), endereço (o CEP preenche rua, cidade e bairro; bairro novo cadastrado ali mesmo), contato e **diretoria** (presidente, vice, 1º/2º tesoureiro, 1º/2º secretário; membros ativos, uma pessoa por cargo, todos opcionais). A igreja nova é sempre **filial da sede** (a sede é única). O nome na tela vem da cidade do endereço ("Filial - Maringá").
- **Desativar** (nada é apagado; dá para reativar): a igreja some do seletor da barra superior e das escolhas de cadastro novo, e **não recebe cadastros novos** (membros, crianças, ministérios, pedidos de oração, usuários; a API recusa). Quem já é dela continua e é editado normalmente (a escolha mostra "(desativada)"). **A sede não se desativa**, nem igreja com **usuários ativos** (trocar a igreja deles antes, em Usuários > Editar).
- Script `scripts/sql/2026-11-29-igreja-ativa.sql` (coluna `church.active`), também no `dump_en.sql`.

---

## Ministérios

Hoje (banco local): 10 ministérios, todos da Sede, cada um com o **tipo** ("Ministério de Jovens") e o **nome próprio** ("Filhos da Promessa"), líder e vice-líder; 169 participações de membros.

- **Etapa 1 (feita, 2026-11-22):** tela Secretaria > Ministérios: lista da igreja escolhida (tipo, nome, líder, vice-líder, número de membros); cadastrar e editar (tipo, nome, igreja, líder e vice-líder buscados entre os membros; líder e vice entram como membros do ministério); **desativar em vez de excluir** (some do formulário do membro; reativar volta); ver os membros do ministério, incluir e tirar. Secretaria/Administrador alteram; quem só consulta vê.
- **Etapa 2 (feita, 2026-11-23):** perfil **Líder de ministério** (FEAT-8). Em Configurações > Usuários e acesso, o administrador liga o usuário ao **cadastro de membro** dele e dá o grupo **Líder de ministério**. Se esse membro é líder ou vice-líder, o usuário vê em Ministérios **só esses ministérios** e **só inclui ou tira membros** (a busca mostra nome, cargo e igreja). Nome, líder, vice e desativar continuam com Secretaria/Administrador. Sozinho, o líder **não vê** Membros, Crianças, os números da tela inicial nem a busca rápida. Com o grupo Usuário também, vê tudo como antes (as permissões se somam).
- **Decidido (2026-11-24):** ninguém entra nem sai de ministério **automaticamente pela idade**. Soldadinhos de Cristo (3–10) e Projeto Aviva (11–17) têm a faixa no próprio ministério; a secretaria escolhe, e as **notificações** avisam quando a criança muda de faixa (ver [Crianças e Adolescentes](#crianças-e-adolescentes) e [docs/PESSOAS_E_FAMILIA.md](docs/PESSOAS_E_FAMILIA.md)).
- **Futuro (app mobile):** levar as funções do **Líder de ministério** (ver os ministérios que lidera, incluir e tirar membros) para o **app mobile**. A API já está pronta para isso: `GET /api/v1/ministries` (só os que ele lidera), `GET /{id}/members`, `GET /{id}/candidates?text=`, `POST /{id}/members` e `POST /{id}/members/remove`, com o grupo Líder de ministério e o usuário ligado ao cadastro de membro.
- **Funções ministeriais no cadastro do membro (feito, 2026-11-24):** o formulário mostra as **7 funções** que não são de ministério (presidente e vice do conselho administrativo, conselho fiscal, 1º/2º tesoureiro, 1º/2º secretário); os detalhes mostram **Funções** e **Liderança**. As **20 de "Líder/Vice-líder de ..."** saíram da lista (`ministerial_role.active`): a liderança vem do cadastro de **Ministérios** e aparece no formulário só para ler. Quem já tinha uma delas continua ligado (histórico). Corrigido junto: salvar pelo formulário apagava as funções do membro. **Resolvido (2026-11-29):** o Reginaldo tinha a função "Vice-líder Ministério Multimídia", mas é vice do Louvor; a função foi tirada dele (`scripts/sql/2026-11-29-reginaldo-vice-multimidia.sql`, também no `dump_en.sql`).

## Crianças e Adolescentes

Decidido em 2026-11-24 (detalhes em [docs/PESSOAS_E_FAMILIA.md](docs/PESSOAS_E_FAMILIA.md), seção 0): cadastro próprio, de 0 a 17 anos, só com pelo menos um **responsável membro** (com grau de parentesco); ministério opcional e compatível com a idade (faixa no próprio ministério: Soldadinhos de Cristo 3–10, Projeto Aviva 11–17); "Tornar membro" migra para o cadastro de pessoas.

- **Etapa 1 (feita, 2026-11-26):** faixa de idade nos ministérios; ministério novo **Projeto Aviva** (Ministério de Adolescentes); líder e vice-líder só com 18 anos ou mais.
- **Etapa 2 (feita, 2026-11-26):** Secretaria > **Crianças** (só Secretaria e Administrador): lista com abas Ativas/Inativas/Todas, filtro de ministério (ou sem ministério) e busca pela criança ou pelo responsável; formulário com nome, nascimento, igreja, ministério (só os da idade; o que a criança já tem fica, mesmo fora da faixa), responsáveis membros com o parentesco (sugere mãe/pai pelo sexo e **incluir o cônjuge vinculado**) e observações; desativar e reativar. O card "Crianças" da tela inicial abre a tela e conta as ativas do cadastro (antes: membros de até 10 anos).
- **Etapa 3 (feita, 2026-11-26):** **notificações** (ver abaixo).
- **Etapa 4 (feita, 2026-11-28):** **"Tornar membro"** no cadastro da criança (a partir de 12 anos, ativa): abre Membros no cadastro novo já preenchido (nome, nascimento, igreja, ministério; pai e mãe pelos responsáveis). Ao salvar, a criança fica como **"Virou membro"** (histórico, inativa; sai da contagem e das notificações). A ficha do membro com menos de 18 mostra os **Responsáveis**.
- **Etapa 5:** card "Crianças" e aniversariantes com o cadastro novo; busca rápida; relatório por ministério com a idade na data do evento (ex.: Dia das Crianças) — feito em 2026-11-30: relatórios Ministérios (só membros) e Crianças e Adolescentes (com a idade numa data) (ver Relatórios).
- **Depois:** saúde (alergias, medicamentos), autorização de imagem e de retirada (conversar com a secretaria).

## Notificações

O sino da barra superior (com o número) abre a tela **Notificações**: cada aviso com data e igreja, "Abrir" (o cadastro da criança, ou Membros para duplicados e cônjuges) e "Dispensar". **Feito em 2026-11-26.** Decidido em 2026-11-24:
- **Calculadas** pela API a partir dos dados (`GET /api/v1/notifications`), num formato padrão (tipo, título, mensagem, data, igreja, para onde leva). Cada regra é uma classe; somem quando a situação é resolvida. O app busca ao entrar, ao voltar à tela inicial e a cada 15 minutos; o sino mostra o número.
- **Quem vê:** Secretaria e Administrador, nas igrejas do alcance.
- **Dispensar:** a secretaria pode dispensar (fica registrado quem e quando).
- **Primeiras:** criança fez 3 anos sem ministério; fez 11 no Soldadinhos de Cristo; fez 18 sem virar membro; cadastros duplicados a juntar; cônjuges a revisar.
- **Alvará das igrejas** (2026-12-01, FEAT-34 no TASKS): avisa 60 dias antes do fim do alvará e depois de vencido (em vermelho), até a data ser atualizada no cadastro da igreja. "Abrir" leva às Igrejas só para o Administrador; a secretaria vê o aviso e pode dispensar (o aviso do próximo alvará volta).
- **Ideia para depois:** push (notificação do Windows ou do app mobile).

## Eventos (feito em 2026-12-01)

Decidido em 2026-12-01 (FEAT-35 no TASKS): **culto regular, culto especial e evento ficam no mesmo cadastro** (o tipo diferencia). Os cultos se repetem até mudarem.
- **Repetição personalizada** (2026-12-01, como na agenda do celular): não repete, ou **a cada N** dias, semanas (marcando os dias: S T Q Q S S D), meses (**no dia 15** ou **no 3º domingo**/"na última sexta", escolhidos livremente) ou anos (dia e mês da data). **Termina:** nunca, numa data ou depois de N vezes.
- **Links das postagens** do evento no Instagram e no Facebook (opcionais); na lista, os ícones copiam o link.
- **Mesmo dia e horário:** ao cadastrar, o app avisa os encontros com os eventos da mesma igreja e diz quem fica em destaque. **Os dois aparecem** na agenda; fica em **destaque** (estrela) o de maior **prioridade** (Normal, Alta, Máxima); empate: especial/evento antes do culto, o que não se repete antes do que se repete.
- **Tela Eventos** (todos veem; Secretaria e Administrador cadastram): abas **Agenda** (a semana, seg a dom, com setas e "Esta semana"; hoje em destaque) e **Eventos cadastrados** (o quando por extenso, a próxima data, editar, encerrar/reativar; "Mostrar encerrados"). Nada é apagado: encerrar tira da agenda.
- Os **7 cultos semanais da Sede** (tabela "Horários dos cultos", Rua Europa, 1098) e a **Santa Ceia** (culto especial, **todo 3º domingo do mês**, 19h00, prioridade Alta: fica em destaque junto do Culto da Família) entram pelo script `2026-12-01-eventos.sql`.
- **Depois:** cancelar uma data só (ex.: feriado), lista de presença por evento. Eventos no app e no site: FEAT-37 (seção "Para o app mobile").

## Relatórios & Documentos

### Relatórios (feito em 2026-11-30)

**Relatórios & Documentos > Relatórios** é a central dos relatórios em PDF (só Secretaria e Administrador; o menu some para os demais). Decidido em 2026-11-30: **lista à esquerda** (agrupada por assunto, com busca sem acento) e **o relatório escolhido à direita**, com os filtros dele e "Gerar PDF" (aguenta 20 ou mais relatórios sem virar uma pilha de cartões). O arquivo vai para **Documentos\eChurch\Relatórios** e abre no leitor. Cabeçalho e rodapé padrão (os mesmos da lista do Vaso de Oração). Para um relatório novo: um item em `report_catalog.dart`, o painel de filtros e a geração no `ReportsViewModel`.

- **Ministérios** (FEAT-28 no TASKS): filtros igreja (começa na igreja em uso; ou todas) e ministério (ou todos os ativos). A4 retrato, um ministério por página: no topo, líder e vice-líder; por pessoa, nº, nome e cargo/função (cargo eclesiástico, Líder, Vice-líder); total no fim. Só membros: as crianças do cadastro próprio ficam para um relatório delas (com a idade numa data, ex.: Dia das Crianças).
- **Crianças e Adolescentes** (FEAT-29 no TASKS, 2026-11-30): os menores de **todos os cadastros** (Crianças e Adolescentes e membros com menos de 18; os adolescentes que já viraram membro também contam). Filtros: igreja, **idade de/até** (padrão 0 a 17) e **idade calculada em** (abre o calendário). Decidido em 2026-11-30: **sem ministérios** (sem filtro, sem separar por ministério) e sem os atalhos Hoje/Dia das Crianças. A4 deitado, uma lista por igreja (uma por página), em ordem de nome: nº, nome, idade na data, nascimento, origem (Criança/Membro), responsáveis e telefone; no fim, o total e a contagem por idade (para os kits).
- **Aniversariantes** (FEAT-30 no TASKS, 2026-11-30): membros e crianças/adolescentes do cadastro; filtros igreja e mês (os 12 a partir do atual; em dezembro, janeiro já é do ano seguinte). A4 deitado, em ordem de dia e nome: dia, nome, idade que completa, nascimento, origem, cargo, igreja e telefone (da criança, o de um responsável); total no fim.
- **Membros** (FEAT-31 no TASKS, 2026-11-30; ajustado em 2026-12-01): filtros igreja, cargo (todos, um cargo ou "Sem cargo"), **ordem** (Alfabética ou Por cargo, com nome dentro do cargo) e **situação** (Ativos, Todos ou só Inativos). A4 deitado, uma igreja por página: nome, cargo (coluna), nascimento, idade, telefone e ministérios; inativos com o ícone de pessoa bloqueada e o nome sem negrito; no fim da igreja, o resumo por cargo.
- **Ajustes de 2026-12-01:** descrição de cada relatório em uma linha só; no cabeçalho do PDF, "Relatório: <nome>"; em Crianças e Adolescentes, o campo **Data** (a data da idade) fica na mesma linha de "Idade de / até", os três com a mesma largura; em Aniversariantes, o Mês ocupa metade da largura da Igreja.
- **Resumo da igreja** (FEAT-33 no TASKS, 2026-12-01; grupo Estatística): filtro igreja. A4 retrato, uma página por igreja (e o total geral em "Todas as igrejas"): membros ativos, inativos e crianças do cadastro; dos ativos, sexo, faixa etária, estado civil, cargo, batismo e participação em ministérios, com quantidade, porcentagem e barra.
- **Calendário** do app (2026-11-30): diálogo próprio (`AppDatePickerDialog`), em português, fundo branco como os outros diálogos, título inteiro, data por extenso e Cancelar/Confirmar (vale também para Membros e Pedido de Oração).
- **Próximos candidatos:** lista de presença.

### Pasta dos documentos (feito em 2026-12-01)

- Os PDFs ficam na **pasta dos documentos**, cada tipo numa subpasta (Credenciais, Relatórios, Documentos, Pedidos de oração). **Padrão:** `<Documentos do Windows>\eChurch`, a pasta Documentos de verdade (o Windows pode levá-la para o OneDrive; antes o app gravava em `%USERPROFILE%\Documents\eChurch`, que fica fora do atalho Documentos nesse caso).
- **Ícone de pasta na barra superior** (Secretaria/Administrador): abre a pasta no Explorador.
- **Configurações > Geral > Pasta dos documentos** (Secretaria/Administrador): mostra a pasta em uso (Padrão ou Escolhida), **Escolher pasta…** (janela do Windows), **Abrir pasta** e **Voltar à padrão**. A escolha vale para este computador (`%APPDATA%\eChurch\preferencias.json`).

### Documentos de membro (feito em 2026-12-01)

- **Ficha do membro** (FEAT-32 no TASKS): ícone de impressão no cadastro do membro (na edição) e em cada linha da lista de membros (Secretaria/Administrador). PDF com o cadastro completo por seções (dados pessoais, responsáveis do menor, contato, endereço, vida na igreja, observações), do que está salvo.
- **Relatórios & Documentos > Documentos** (só Secretaria/Administrador): lista com **Declaração de membro**, **Carta de recomendação** (válida por 90 dias) e **Carta de transferência**; busca do membro ativo pelo nome; nas cartas, a igreja de destino (obrigatória) e a cidade. Texto padrão no masculino ou feminino pelo sexo do cadastro, com a linha de assinatura da pastora presidente (Joana Pereira dos Santos), que assina à mão: sem a imagem da assinatura (decidido em 2026-12-01). PDFs em Documentos\eChurch\Documentos.
- A carta de transferência **não desativa** o membro: isso continua no cadastro, com o motivo "Transferido para outra igreja".

### Credenciais (carteirinhas) de membro (feito em 2026-11-29)

**Antes:** o endpoint antigo (`POST /people/generate-credentials`) não gerava nada: o modelo `carteirinha.jrxml` era do Jaspersoft Studio 6 (o JasperReports 7 não abre), usava as classes de antes da tradução para o inglês e a exportação para PDF importava um pacote que não existe mais. O erro virava "204 sem conteúdo".

**Agora** (**Relatórios & Documentos > Credenciais**, só Secretaria/Administrador; credencial e carteirinha são a mesma coisa; FEAT-27 no TASKS):
- Tela no mesmo padrão das outras listas (2026-11-29): cabeçalho, barra com as abas à esquerda e igreja/imprimir/busca à direita, tabela com títulos fixos (Nome, Cargo, Igreja, Situação) e contagem no rodapé.
- Lista dos membros **ativos**, com **filtro por igreja** (começa na igreja em uso; "Todas as igrejas" mostra a igreja em cada linha), abas **Pendentes** (nunca impressas) e **Todas** (para **reimprimir**), busca pelo nome, marcar um a um ou "marcar todas as que podem ser impressas".
- **Imprimir**: gera o PDF (4 por folha A4, mesmo visual de antes), grava em **Documentos\eChurch\Credenciais** e abre no leitor; os escolhidos ficam marcados como impressos.
- **Não pode ser impressa** (aviso no topo e o motivo na linha; a caixa fica bloqueada; a API recusa também): **sem CPF** ou **sem RG** (o QR Code de validação usa os documentos), **sem data de nascimento**, ou **abaixo da idade de "Tornar membro"** (regras do sistema; hoje 12). Crianças e Adolescentes do cadastro próprio não têm carteirinha.
- Decidido (2026-11-29): a assinatura continua como era (imagem `sign.jpg` e "Pastor(a) Presidente Joana Pereira dos Santos" no modelo); marca como impressa ao imprimir os selecionados.
- **Página de validação do QR Code** (pública; usada, por exemplo, na portaria de hospitais para a capelania): refeita com a identidade do site; mostra "Credencial válida", nome, cargo, CPF e RG completos (decidido em 2026-11-29: completos, para conferir com o documento oficial com foto), igreja e ministérios; para quem tem **cargo eclesiástico**, a base legal da assistência religiosa (Art. 5º, VII da Constituição e Lei 9.982/2000). O QR Code de **membro desativado** (ou juntado como duplicado) dá "Credencial não encontrada".
- O início do link do QR Code saiu do modelo: `echurch.credential.validation-url` (variável `ECHURCH_CREDENTIAL_VALIDATION_URL`, padrão o do site de hoje).

### Pedidos de oração para o vaso de oração

**Feito (2026-11-20):** tela "Pedido de Oração" (Secretaria → Pedido de Oração) e API (`/api/v1/prayer-requests`).

Regras decididas:
- **Origem:** a equipe registra pelo desktop; a **comunidade** vai enviar pelo **app mobile futuro**, sem login (qualquer pessoa pode pedir; a igreja é opcional). Pedido **sem igreja** fica com a **Sede**.
- **Situações:** Novo → **No vaso** (fim do ciclo). Pedido que não condiz com a proposta (ofensas, propaganda) → **Rejeitado** (motivo opcional) → pode ser **excluído** da lista: nada é apagado, só o administrador vê os excluídos e pode restaurar.
- **Secretaria:** no Novo, marca no vaso (um, vários, a página toda ou **todos os novos**), rejeita e edita (só os que a própria igreja registrou); no Rejeitado, exclui. **Depois do vaso, nada.**
- **Administrador:** o mesmo, e ainda: no vaso, rejeitar ou **voltar para novo**; rejeitado, voltar para novo; excluído, restaurar; edita qualquer pedido registrado pela equipe.
- **Pedidos da comunidade não são editados** (as palavras são de quem pediu); só vão para o vaso ou são rejeitados.
- **Usuário de consulta:** registra e vê só os que ele registrou.
- As ações de cada pedido vêm da API (`actions`): as regras ficam num lugar só e o app só mostra os botões permitidos.

**Feito (2026-11-29, FEAT-5): "Marcar no vaso" imprime.** Ao marcar (selecionados ou todos os novos), o app gera a **lista em A4** desses pedidos e abre no leitor de PDF (grava em Documentos\eChurch\Pedidos de oração). Cada pedido: número, nome, data (e a igreja, quando a lista junta mais de uma), o texto do pedido; total no fim; um pedido não é quebrado entre páginas. Se a lista falhar, os pedidos continuam no vaso e o aviso diz para reimprimir. **Reimprimir:** aba "No vaso", escolher os pedidos e "Imprimir (vaso)" (Secretaria/Administrador; não muda nada).

**Filtro por igreja (2026-11-29):** lista de escolha com cada igreja e "Todas as igrejas" (começa na igreja em uso); a coluna **Igreja** aparece sempre ("Sem igreja (Sede)" nos pedidos sem igreja), para a lista não mudar de forma ao trocar o filtro. "Enviar todos ao Vaso de Oração" vale para a igreja escolhida ou, em "Todas as igrejas", para todas as do alcance (a lista sai com a igreja em cada pedido). Textos: sempre "Vaso de Oração" por extenso ("Enviar ao Vaso de Oração", aba "Vaso de Oração", "Imprimir a lista de novo").

**Cabeçalho e rodapé padrão dos relatórios (2026-11-29):** decidido não usar o `letterheader-mockup.png` (72 dpi, faixas verdes até a borda gastam tinta e saem cortadas, verde e arte antigos). No lugar, desenhado no próprio modelo, no padrão das páginas públicas: logo redonda, "Igreja Missionária **Deus é Fiel**", título do relatório, igreja e "Impresso em", filete verde fino; rodapé com contato e "Página X de Y". Os próximos relatórios copiam esse cabeçalho e rodapé (`pedidos-oracao.jrxml`).

**A fazer:**
- **App mobile da comunidade — decidido (2026-11-29): os pedidos do app chegam sempre como da Sede** (o app não pergunta a igreja; a Sede distribui se precisar). Ao fazer o app, o envio público deve ignorar a igreja e gravar o pedido como da Sede (hoje `POST /api/v1/public/prayer-requests` aceita `churchId` opcional).
- **App mobile da comunidade (envio):** usar o envio público (`POST /api/v1/public/prayer-requests` e `GET /api/v1/public/churches`). Já existe, mas **desligado** (`echurch.public-prayer-requests.enabled=false`; ligado só no perfil dev). Antes de ligar em produção, avaliar proteção extra contra spam (captcha ou verificação no app), além do limite de 5 envios por IP a cada 15 minutos.
- Limpar os 1.817 registros antigos do site (spam) quando não precisar mais deles para testar o layout.

---

## Configurações > Geral (feito em 2026-11-29)

Tela **Configurações > Geral** (FEAT-25 no TASKS), para todos os usuários:

1. **Preferências de cada usuário — na geladeira** (decidido em 2026-11-29; não aparece na tela): igreja que abre por padrão no seletor (para quem alcança mais de uma), tamanho da letra e tema (claro/escuro), "Lembrar-me" e encerrar as sessões abertas em outros dispositivos (a API já tem o `logout-all`).
2. **Sobre o sistema — feito:** só a versão do app (a do `pubspec.yaml`; `Environment.appVersion`, e um teste falha se as duas ficarem diferentes) e "Desenvolvido por MHCodes - Michael Handrey dos Santos Augusto". Decidido (2026-11-29): nada técnico na tela (versão da API, Java, banco e situação do banco ficaram de fora; a situação do banco continua no `/actuator/health` e no log da partida). Link para o Manual do app, quando existir.
3. **Regras do sistema — feito:** três idades, que antes eram fixas no código, viram configuração (todos veem; **só o Administrador altera**; a API confere):
   - **Criança até** (10): "criança" no painel e nos aniversariantes;
   - **Tornar membro a partir de** (12);
   - **Maioridade** (18): o cadastro de Crianças e Adolescentes vai até um ano antes (e as faixas de ministério), o filtro "Menores de N", líder/vice de ministério com N anos ou mais, o aviso "fez N anos" e o nome da mãe obrigatório.
   Coerência: criança até < Tornar membro ≤ maioridade, com a maioridade de 16 a 21. As faixas próprias de cada ministério (Soldadinhos 3–10, Aviva 11–17) continuam no cadastro de Ministérios. Script `scripts/sql/2026-11-29-regras-do-sistema.sql` (tabela `system_rules`, uma linha; vazia = os valores de antes), também no `dump_en.sql`.

Menu (2026-11-29): Igrejas fica em Secretaria, acima de Pedido de Oração; Eventos aparece como "Em breve" (como Financeiro e Pastoral). Em 2026-12-01 Eventos saiu do "Em breve" (ver Eventos).

---

## Para o app mobile (planejado em 2026-12-04)

O app (`eChurchApp`, ver o ROADMAP dele) é da **comunidade** (história, eventos, oração) e da **secretaria** (apelo e
foto do membro). O desktop ganha:

- ✅ **História da Igreja** (FEAT-36, feito em 2026-12-05: Secretaria > História da Igreja, com prévia ao lado): cadastro do texto que antes era fixo no site, editado pela Secretaria e pelo
  Administrador. Tela com: data de fundação, título, texto de abertura, parágrafos (`{anos}` vira os anos de ministério),
  lema e os cartões (ícone de uma lista, etiqueta, título e texto; dá para incluir, tirar e reordenar). O site e o app leem daqui.
- **Eventos: público ou interno** (FEAT-37): escolha obrigatória no cadastro de eventos (**Público** — aparece no app e no
  site — ou **Interno**), **sem opção marcada** em evento novo: sem escolher, o campo mostra o erro e não salva
  (decidido em 2026-12-04). Os eventos que já existem ficam públicos. Na lista, um ícone indica os públicos.
- **Foto do membro** (FEAT-39): no formulário do membro, a foto (3×4) com o botão da **câmera/QR Code**: abre o QR,
  o app lê, tira a foto e ela aparece no formulário; salva junto com o cadastro (vale para cadastro novo também).
  A foto aparece também nos detalhes do membro e, depois, na credencial.
  Pacotes previstos: `qr_flutter` (QR) e `web_socket_channel` (aviso da foto).

## Manual do app (ideia, 2026-11-29)

Um manual das funções do app, escrito a partir do código e das telas, e aberto dentro do próprio app.

- **Conteúdo:** uma seção por tela (Painel, Membros, Crianças e Adolescentes, Ministérios, Pedidos de oração, Notificações, Usuários...): o que ela faz, cada botão e filtro, e as regras que valem (quem pode o quê, membros não são excluídos, nada muda de faixa sozinho...). Fonte: o código e as decisões deste ROADMAP, do TASKS e de `docs/PESSOAS_E_FAMILIA.md`. Arquivos Markdown em `assets/manual/`, dentro do app (funciona sem internet e acompanha a versão).
- **No app:** item **"Ajuda"** no menu lateral, com índice e busca por palavra; botão **"?"** em cada tela abrindo direto a seção dela. Cada perfil vê só o que pode fazer (quem só consulta não vê desativar membro; o Administrador vê também Usuários).
- **Imagens das telas:** geradas pelos testes de widget, que já montam as telas com dados de exemplo (sem API e sem dados reais de membros). Um comando refaz todas quando uma tela muda. Cuidado: carregar as fontes reais nos testes (sem isso o texto sai em quadradinhos).
- **Manutenção:** mudou uma tela, atualiza a seção dela (e a imagem) no mesmo commit, como já é feito com este ROADMAP.
- **Ordem sugerida:** 1) texto + tela de Ajuda; 2) botão "?" nas telas; 3) imagens automáticas.
- **Descartado para as imagens:** prints do app aberto com o banco local (mostrariam dados reais de membros).

---

## Autenticação

### Recuperação de senha por e-mail

**Status:** na geladeira (decidido em 2026-11-19). Por enquanto, o administrador redefine a senha pela tela de usuários.

**Hoje:** o botão "Esqueceu a senha?" da tela de login orienta a falar com o administrador da igreja. Ele gera uma senha provisória na tela de usuários, e o usuário cadastra uma nova senha no primeiro acesso.

**Objetivo:** o próprio usuário redefinir a senha, sem depender do administrador.

**Fluxo proposto:**
1. Na tela de login, o usuário informa o login ou o e-mail.
2. O backend envia um link ou código de uso único para o e-mail cadastrado.
3. O usuário informa o código e cadastra a nova senha, com a mesma regra de força da troca de senha.

**Backend (e-Church):**
- Configurar envio de e-mail (SMTP), com credenciais por variável de ambiente.
- Criar tabela de tokens de redefinição: hash do token, usuário, expiração curta (ex.: 30 min) e uso único.
- `POST /api/v1/auth/password-reset/request`: sempre responde 200, exista ou não o usuário (sem enumeração de usuários). Com limite de tentativas por IP e por login.
- `POST /api/v1/auth/password-reset/confirm`: valida o token, aplica a `PasswordPolicy` e revoga todas as sessões do usuário.

**App (eChurchDesktop):**
- Tela "Esqueceu a senha?" com o pedido do código.
- Tela de nova senha, reaproveitando a checagem de regras da tela de primeiro acesso.

**Pré-requisito:** usuários com e-mail cadastrado e verificado.
