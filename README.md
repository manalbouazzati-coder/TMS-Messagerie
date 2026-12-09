# TMS Messagerie — SmartParcel

Interface frontend de démonstration pour le pilotage des opérations de messagerie.

## Démarrer le projet

Prérequis : Node.js (version 18 ou supérieure) et npm.

```bash
npm install
npm run dev
```

Ouvrir ensuite l'adresse locale indiquée par Vite (généralement http://localhost:5173).

Pour vérifier la compilation :

```bash
npm run build
```

## Périmètre fonctionnel

La navigation reprend les processus du fichier Draw.io :
1. Vue globale / tableau de bord
2. Commande et création colis
3. Planification des tournées
4. Ramassage
5. Réception et tri au hub
6. Convoyage entre hubs
7. Livraison et points relais
8. Échecs et retours
9. Contrats sous-traitants
10. Paiement et reversement

Le tableau de bord et les écrans de navigation constituent une première maquette frontend. Les chiffres affichés sont fictifs et servent uniquement à illustrer l'interface. Aucune API, base de données, authentification ou donnée temps réel n'est encore connectée.

## Architecture cible

Le module Messagerie suit le parcours physique des colis et leur traçabilité. Les opérations d'affectation des véhicules, chauffeurs, voyages et tournées devront être intégrées avec le périmètre Exploitation transport. Les règles de facturation, COD et reversement relèvent de l'intégration Finance.
