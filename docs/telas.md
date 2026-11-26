# Telas do app

Todas as telas seguem o mesmo padrão do professor: **Factory** monta a cena,
**ViewModel** guarda o estado e as ações, **Coordinator** decide para onde ir,
**Server\*** busca os dados (versão `Default*` offline e versão `*Impl` real) e
**View** só desenha.

| Tela | Pasta em `apps/mobile/lib/scenes/` | O que faz |
| --- | --- | --- |
| Login | `login/` | E-mail e senha, erros por campo, entra na biblioteca. |
| Biblioteca | `library/` | Resumo do ano, barras por gênero, busca (com pausa de 350 ms), filtros de status e tipo, lista por mês, botão de novo item, abas e tema claro/escuro. |
| Detalhe do item | `item_detail/` | Dados do item, nota em estrelas, observação, editar e excluir (com confirmação). |
| Novo item / editar | `item_form/` | Livro, série ou filme; status; datas; páginas, temporadas ou duração; autor; nota; observação; validações. |
| Perfil | `profile/` | Nome e foto, salvar, sair da conta, aba inferior. |

## Navegação

`AppNavigation` (interface) é o único contrato que os coordinators conhecem.
`AppRouter` implementa e monta as telas.

- Abas **Biblioteca** e **Perfil**: `showLibrary()` e `showProfile()` trocam a tela raiz, sem animação.
- Item e formulário: `showItemDetail(id)` e `showItemForm(item:)` abrem por cima e devolvem um `Future` que termina quando a pessoa volta. A tela de baixo usa isso para ler os dados de novo (por exemplo, a biblioteca depois de editar ou excluir).
- `goBack()` fecha a tela atual e `toggleTheme()` troca o tema.

## Regras que as telas respeitam

- A nota vai de 1 a 10 e aparece como estrelas (nota ÷ 2).
- Data de início é obrigatória para "em andamento"; data de fim, para "concluído", e não pode ser antes do início.
- Mudar o status para "quero" limpa datas e nota; mudar o tipo limpa páginas, temporadas ou duração.
- Erros vêm do `Result` do core, com mensagem em português.
