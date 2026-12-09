# Référentiel des processus métier SmartParcel

Le fichier Draw.io source comprend 10 pages et reste la référence fonctionnelle.

| Page | Processus | Éléments fonctionnels à respecter |
|---|---|---|
| 0 | Vue globale | Commande → création colis → planification → collecte → hub → transfert éventuel → livraison → paiement |
| 1 | Commande et création colis | Origine boutique/relais/entrepôt ; code-barres unique ; poids/volume ; étiquette standard ou banalisée ; CREATED puis AWAITING_PICKUP |
| 2 | Planification | Zones fixes ; méthode plus proche voisin ; 75 points maximum ; capacité véhicule ; ressources internes ou sous-traitants ; manifeste |
| 3 | Ramassage | Demande ; client ou point relais ; scan ; contrôle poids/volume ; COLLECTED ou échec/reprogrammation |
| 4 | Réception et tri | Déchargement ; scan ; rapprochement manifeste ; anomalies ; AT_HUB ; tri local ou inter-hubs |
| 5 | Convoyage | Ordre de transfert ; véhicule et chauffeur ; capacité ; manifeste ; IN_TRANSIT ; incident et réception |
| 6 | Livraison et points relais | OUT_FOR_DELIVERY ; domicile/relais ; COD ; preuve ; DELIVERED ou DELIVERY_FAILED |
| 7 | Échecs et retours | Motif obligatoire ; limite de tentatives ; reprogrammation ; RETURN_PENDING, RETURNING, RETURNED |
| 8 | Contrats sous-traitants | Devis ; capacité ; contrat et tarifs ; relevés de voyages ; facture ; règlement |
| 9 | Paiement et reversement | Prépaiement, port dû, COD ; rapprochement ; facture ; reversement marchand |

## Règles de gestion du PDF
- Seules les expéditions confirmées sont prises en charge.
- Le code-barres d'un colis est unique.
- Une expédition ne possède qu'un plan d'acheminement actif à un instant donné.
- Un colis ne peut pas être présent dans deux hubs simultanément ni chargé dans deux véhicules.
- Toute tentative échouée doit avoir un motif (RG-M10).
- Une livraison réussie doit disposer d'une preuve conforme (RG-M11).
- Chaque transition de statut crée un événement TRACKING_EVENTS ; les événements historiques ne sont pas écrasés (RG-M12 et RG-M13).
- Un transfert doit relier deux hubs différents (RG-M07).

## Priorités de l'architecture
- P1 : hubs/villes, acheminement, étapes colis, collectes, réception/scan, transferts, tracking/statuts, tentatives et preuve de livraison.
- P2 : incidents, retours, emplacements internes, KPI opérationnels.
- P3 : groupage, réacheminement dynamique multi-hubs, tri et affectation intelligents.

Le PDF de conception et le fichier Draw.io original doivent être conservés dans docs/sources/. Cette synthèse ne les remplace pas.
