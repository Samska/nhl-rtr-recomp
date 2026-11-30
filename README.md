# NHL Rock the Rink Recompiled

Recompilação estática (PlayStation → PC nativo) de **NHL Rock the Rink**
(EUA, SLUS-01085), feita com [PSXRecomp](https://github.com/RetroPortingToolKit/psxrecomp)
e o launcher [recomp-ui](https://github.com/RetroPortingToolKit/recomp-ui).

*English summary below.*

> **Este repositório não contém nenhum dado do jogo.** Nada de imagem de disco,
> BIOS, texturas, áudio, vídeo, texto ou código recompilado. Você usa o **seu
> próprio dump** do disco, e o script de setup gera tudo localmente na sua máquina.

## O que vem configurado

| Recurso | Padrão |
|---|---|
| Resolução interna | 4K (2880×2160) |
| PGXP (geometria, perspectiva, CPU, depth buffer) | ligado |
| Filtro de textura | xBR, anisotrópico 16×, mipmap |
| Widescreen 16:9 (mod `nhl.enhancement.widescreen`) | ligado no jogo; menus e telas 2D ficam 4:3 |
| Velocidade do CD | 4× (mod `psx.enhancement.cd-speed`) |
| Blending preciso, áudio SPU HQ, FMV bicúbico | ligado |
| Rewind | F8 |
| Overlays FRONT.BIN / INGAME.BIN | pré-compilados nativos a partir do seu disco |

Ajuste tudo em `build-release\settings.toml` (lista de opções em
`psxrecomp/recompiler/src/player_settings.h`). F10 abre o menu do launcher dentro do jogo.

## Requisitos (Windows 10/11, x64)

- [Git para Windows](https://git-scm.com/download/win)
- [Python 3.11+](https://www.python.org/downloads/) (marque "Add python.exe to PATH")
- ~6 GB livres e conexão com a internet (submódulos + toolchain clang/cmake,
  baixado automaticamente pelo PSXRecomp para `%USERPROFILE%\.local\share\retcomm`)
- Seu dump de **NHL Rock the Rink (USA)** em `.cue` + `.bin`. O setup confere os hashes:

| Data track | Valor |
|---|---|
| Tamanho | 517174224 bytes |
| MD5 | `7716e2703cae647b647b560f77f2860e` |
| SHA-1 | `075e745790b520ae12a810878b6dc899a9c9fa0c` |

Não é preciso BIOS: o runtime usa o OpenBIOS (MIT) que vem com o PSXRecomp.

## Instalação

No PowerShell:

```powershell
git clone --recursive https://github.com/Samska/nhl-rtr-recomp.git
cd nhl-rtr-recomp
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Disc "C:\caminho\NHL Rock the Rink.cue"
```

O setup:

1. baixa os submódulos e aplica `patches/` ao PSXRecomp;
2. prepara o toolchain clang/cmake;
3. confere o seu disco;
4. recompila o executável e os overlays do jogo para C **a partir do seu disco** (`generated/`, nunca versionado);
5. compila `build-release\NHL_Rock_the_Rink_Recompiled.exe`;
6. instala as configurações padrão e cria um atalho na Área de Trabalho.

A primeira execução leva de 20 a 60 minutos, conforme a máquina. Para atualizar,
rode `git pull`, `git submodule update --init --recursive` e o setup de novo.
Suas configurações em `build-release\settings.toml` não são sobrescritas.

## Jogar

Use o atalho **NHL Rock the Rink (Recomp)** ou, dentro de `build-release\`:

```powershell
.\NHL_Rock_the_Rink_Recompiled.exe --game game.toml --disc "..\disc\NHL Rock the Rink.cue" --no-launcher
```

Sem `--no-launcher` abre o launcher do recomp-ui (controles, mods, disco).
Saves ficam em `build-release\saves\`.

## Conteúdo opcional que não está aqui

Rosters atualizados, texturas HD e tradução PT-BR são derivados dos dados do
jogo e **não são distribuídos** neste repositório. Se forem publicados, será
como ferramentas que geram esse conteúdo a partir do seu disco.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `game.toml`, `game_options.toml` | config do título para o PSXRecomp |
| `seeds/ghidra_funcs.txt` | endereços de funções (só números) para o recompilador |
| `aot/overlays.json` | perfil declarativo dos overlays (endereços e hashes, sem bytes do jogo) |
| `src/`, `mods/` | plugin e pacote do widescreen 16:9 |
| `config/` | `settings.toml` e estado dos mods padrão |
| `patches/` | ajuste local no PSXRecomp (registro de testes no configure) |
| `scripts/setup.ps1` | instalação completa |
| `psxrecomp/`, `recomp-ui/` | submódulos (não vendorizados) |

## Licença

Os arquivos deste repositório estão sob a [licença MIT](LICENSE). O PSXRecomp é
licenciado sob [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0)
com as [permissões adicionais](https://github.com/RetroPortingToolKit/psxrecomp/blob/main/PERMISSIONS.md)
do autor: o executável que você compila é **apenas para uso gratuito e não comercial**.
NHL Rock the Rink e todo o seu conteúdo pertencem aos respectivos detentores.
Este projeto não é afiliado a eles.

---

## English summary

Static recompilation of **NHL Rock the Rink** (USA, SLUS-01085) using PSXRecomp.
**No game data is included.** Requirements: Windows x64, Git, Python 3.11+, and your
own dump (hashes above). Run:

```powershell
git clone --recursive https://github.com/Samska/nhl-rtr-recomp.git
cd nhl-rtr-recomp
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Disc "C:\path\NHL Rock the Rink.cue"
```

The script verifies your disc, recompiles the game and its overlays locally, builds
`build-release\NHL_Rock_the_Rink_Recompiled.exe` with 4K/PGXP/xBR/16:9 defaults, and
creates a desktop shortcut. Repo files are MIT; PSXRecomp is PolyForm Noncommercial
(free, non-commercial use only).
