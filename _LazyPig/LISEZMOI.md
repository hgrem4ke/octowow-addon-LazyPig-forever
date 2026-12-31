# LazyPig pour OctoWoW Forever (7.0.1)

Adaptation de [Obsideus' LazyPig](https://github.com/obs1deus/obsideus_lazypig) (Ogrisch, mrmr, Lexie, TrumpetX, Obsideus) au client Forever. Le code a été réécrit, car le client moderne n'a plus les fonctions du 1.12.

Options : `/lp` ou `/lazypig`.

## Jets de dés automatiques

Au départ, seuls le Corrupted Sand et les Necrotic Runes se tirent tout seuls, en Need. Tout le reste est sur « By hand » : choisissez dans `/lp`.

- Raids classiques : ZG, MC, BWL, AQ, Naxxramas, Alterac.
- OctoWoW : Corrupted Sand (Black Morass), Arcane Essence et Overcharged Ley Energy (Karazhan), Dreamscale et fragments de rêve (Emerald Sanctum).
- Vos propres objets : glissez-les dans la fenêtre, ou tapez `/lp need Emberstone`, `/lp greed ...`, `/lp pass ...`, `/lp remove ...`. Ils passent avant les autres règles.

## Raccourcis

| Touches | Action |
| --- | --- |
| Ctrl+Alt | Jets sur les objets verts, confirmer une fenêtre, accepter ou lancer un échange, envoyer le courrier |
| Ctrl+Maj | Suivre la cible |
| Alt+Maj | Inspecter la cible |
| Ctrl+Alt+Maj (0,8 s) | Se déconnecter |
| Alt chez un marchand | Vendre les objets gris et réparer |
| Maj devant un PNJ | Prendre et rendre les quêtes, répéter celle sur laquelle vous avez cliqué |

AltGr compte comme Ctrl+Alt. Rien ne se déclenche pendant que vous écrivez.

## Différences avec la version 1.12

- Déjà faits par le client, donc non repris : clic droit pour mettre un objet dans le courrier, l'échange ou l'hôtel des ventes ; séparation des piles.
- Non repris, car le client demande un vrai clic : s'inscrire et entrer en champ de bataille, créer ou acheter aux enchères, cibler le porteur du drapeau.
- Enlever Salut et les autres buffs ne marche tout seul que hors combat. En combat, attribuez la touche « Remove Salvation » dans les raccourcis du jeu.
- En donjon et en raid, les phrases simples des PNJ ne sont jamais choisies toutes seules, car elles lancent souvent un événement ou un boss.
