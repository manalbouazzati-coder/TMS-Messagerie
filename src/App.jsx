import { useState } from 'react';

const navigation = [
  { section: 'PILOTAGE', items: [
    ['▦', 'Tableau de bord', 'dashboard'],
    ['▣', 'Expéditions & colis', 'shipments'],
  ]},
  { section: 'OPÉRATIONS', items: [
    ['↗', 'Planification des tournées', 'planning'],
    ['⌖', 'Ramassages', 'pickups'],
    ['▤', 'Réception & tri au hub', 'sorting'],
    ['⇄', 'Transferts inter-hubs', 'transfers'],
    ['⌁', 'Livraisons & points relais', 'delivery'],
    ['↩', 'Échecs & retours', 'returns'],
  ]},
  { section: 'GESTION', items: [
    ['♧', 'Sous-traitants & contrats', 'partners'],
    ['◫', 'Facturation & reversement', 'finance'],
  ]},
];

const shipments = [
  { id: 'SP-2026-08421', client: 'Maison Liora', destination: 'Fès', hub: 'Casablanca', date: '09 déc. 2026', status: 'En transit', tone: 'blue' },
  { id: 'SP-2026-08420', client: 'Tech Avenue', destination: 'Marrakech', hub: 'Casablanca', date: '09 déc. 2026', status: 'À livrer', tone: 'orange' },
  { id: 'SP-2026-08419', client: 'Noura Store', destination: 'Casablanca', hub: 'Casablanca', date: '09 déc. 2026', status: 'Livré', tone: 'green' },
  { id: 'SP-2026-08418', client: 'Urban Home', destination: 'Fès', hub: 'Marrakech', date: '08 déc. 2026', status: 'Incident', tone: 'red' },
  { id: 'SP-2026-08417', client: 'Atlas Market', destination: 'Marrakech', hub: 'Casablanca', date: '08 déc. 2026', status: 'En attente', tone: 'gray' },
];

const modules = {
  shipments: { title: 'Expéditions & colis', subtitle: 'Création des colis, étiquetage et suivi des expéditions.', process: 'Processus 1 · Commande et création colis', tasks: ['Créer un colis et son code-barres unique', 'Enregistrer le poids et le volume', 'Choisir une étiquette standard ou banalisée', 'Contrôler la conformité avant collecte'] },
  planning: { title: 'Planification des tournées', subtitle: 'Regroupement par zones, affectation des ressources et validation des tournées.', process: 'Processus 2 · Planification des tournées', tasks: ['Regrouper les points par zone fixe', 'Vérifier la limite de 75 points et la capacité véhicule', 'Affecter une ressource interne ou un sous-traitant', 'Valider le plan et générer le manifeste'] },
  pickups: { title: 'Ramassages', subtitle: 'Organisation et suivi des collectes chez les marchands et aux points relais.', process: 'Processus 3 · Ramassage', tasks: ['Consulter les demandes de ramassage', 'Confirmer le créneau de collecte', 'Scanner les colis collectés', 'Signaler les écarts et reprogrammer si nécessaire'] },
  sorting: { title: 'Réception & tri au hub', subtitle: 'Contrôle des colis reçus, gestion des anomalies et orientation vers la prochaine étape.', process: 'Processus 4 · Réception et tri au hub', tasks: ['Enregistrer l’arrivée du véhicule', 'Scanner les colis et rapprocher le manifeste', 'Déclarer les colis manquants ou endommagés', 'Trier par zone ou hub de destination'] },
  transfers: { title: 'Transferts inter-hubs', subtitle: 'Préparation, expédition et réception des transferts entre les hubs.', process: 'Processus 5 · Convoyage entre hubs', tasks: ['Créer un ordre de transfert', 'Contrôler la capacité et préparer le chargement', 'Enregistrer le départ et le suivi du trajet', 'Réceptionner au hub de destination'] },
  delivery: { title: 'Livraisons & points relais', subtitle: 'Suivi des tournées de distribution, preuves de livraison et encaissements à la porte.', process: 'Processus 6 · Livraison et points relais', tasks: ['Charger les colis et démarrer la tournée', 'Notifier le destinataire', 'Enregistrer la preuve de livraison', 'Clôturer la tournée et rapprocher les encaissements'] },
  returns: { title: 'Échecs & retours', subtitle: 'Gestion des tentatives échouées et du parcours de logistique inverse.', process: 'Processus 7 · Échecs et retours', tasks: ['Enregistrer le motif obligatoire de l’échec', 'Programmer une nouvelle tentative', 'Créer une demande de retour', 'Suivre la restitution au marchand'] },
  partners: { title: 'Sous-traitants & contrats', subtitle: 'Référentiel des partenaires, grilles tarifaires et contrôle des prestations.', process: 'Processus 8 · Contrats sous-traitants', tasks: ['Consulter les contrats et capacités', 'Enregistrer les devis et tarifs', 'Suivre les voyages réalisés', 'Contrôler les factures avant règlement'] },
  finance: { title: 'Facturation & reversement', subtitle: 'Suivi des frais de transport, encaissements COD et reversements marchands.', process: 'Processus 9 · Paiement et reversement', tasks: ['Consulter les conditions de règlement', 'Rapprocher les encaissements', 'Émettre les factures', 'Suivre les reversements aux marchands'] },
};

function App() {
  const [active, setActive] = useState('dashboard');
  const [query, setQuery] = useState('');
  const [period, setPeriod] = useState('Aujourd’hui');
  const [mobileOpen, setMobileOpen] = useState(false);
  const currentModule = modules[active];
  const filtered = shipments.filter(s => [s.id, s.client, s.destination, s.status].join(' ').toLowerCase().includes(query.toLowerCase()));

  const selectPage = (id) => { setActive(id); setMobileOpen(false); };

  return <div className="app-shell">
    <aside className={`sidebar ${mobileOpen ? 'sidebar-open' : ''}`}>
      <div className="brand">
        <div className="brand-mark">S</div>
        <div><strong>smartparcel</strong><span>TRANSPORT MANAGEMENT</span></div>
        <button className="close-menu" onClick={() => setMobileOpen(false)}>×</button>
      </div>
      <div className="workspace"><span className="workspace-icon">⌂</span><div><b>Réseau national</b><small>3 hubs opérationnels</small></div><span className="chevron">⌄</span></div>
      <nav>
        {navigation.map(group => <div className="nav-group" key={group.section}>
          <div className="nav-label">{group.section}</div>
          {group.items.map(([icon, label, id]) => <button key={id} onClick={() => selectPage(id)} className={`nav-item ${active === id ? 'active' : ''}`}>
            <span className="nav-icon">{icon}</span><span>{label}</span>{id === 'returns' && <i className="nav-count">4</i>}
          </button>)}
        </div>)}
      </nav>
      <div className="sidebar-bottom">
        <div className="help-card"><div className="help-icon">?</div><div><b>Besoin d’aide ?</b><small>Consulter le guide TMS</small></div><span>↗</span></div>
        <div className="profile"><div className="avatar">MB</div><div><b>Manal Bouazzati</b><small>Administratrice</small></div><span className="profile-more">•••</span></div>
      </div>
    </aside>
    {mobileOpen && <button className="scrim" aria-label="Fermer le menu" onClick={() => setMobileOpen(false)} />}
    <main className="main">
      <header className="topbar">
        <button className="mobile-menu" onClick={() => setMobileOpen(true)}>☰</button>
        <div className="breadcrumb">SmartParcel <span>/</span> <b>{currentModule?.title || 'Tableau de bord'}</b></div>
        <div className="top-actions"><div className="system-status"><i></i> Système opérationnel</div><button className="icon-button" aria-label="Notifications">♧<em></em></button><div className="top-avatar">MB</div></div>
      </header>

      {active === 'dashboard' ? <div className="page-content">
        <div className="page-heading">
          <div><div className="eyebrow">VUE D’ENSEMBLE</div><h1>Tableau de bord</h1><p>Suivez l’activité de votre réseau de messagerie en temps réel.</p></div>
          <div className="heading-actions"><select value={period} onChange={e => setPeriod(e.target.value)}><option>Aujourd’hui</option><option>Cette semaine</option><option>Ce mois</option></select><button className="primary-button" onClick={() => selectPage('shipments')}>＋ Nouvelle expédition</button></div>
        </div>
        <div className="date-strip"><span className="calendar-icon">▦</span> Mardi 09 décembre 2026 <span className="date-divider">·</span> Données de démonstration</div>
        <section className="kpi-grid">
          <Kpi title="Colis pris en charge" value="1 284" change="+12,8%" note="vs période précédente" icon="▣" color="violet" />
          <Kpi title="En cours d’acheminement" value="386" change="+6,2%" note="vs période précédente" icon="⇄" color="blue" />
          <Kpi title="Livraisons réussies" value="842" change="+8,4%" note="vs période précédente" icon="✓" color="green" />
          <Kpi title="Livraisons en échec" value="56" change="-2,1%" note="vs période précédente" icon="!" color="orange" />
        </section>
        <section className="content-grid">
          <div className="panel performance-panel">
            <div className="panel-heading"><div><h2>Performance des livraisons</h2><p>Évolution du volume traité sur la période</p></div><button className="more-button">•••</button></div>
            <div className="chart-legend"><span><i className="legend-dot delivered"></i>Livrés</span><span><i className="legend-dot pending"></i>En cours</span></div>
            <div className="chart">
              <div className="y-labels"><span>1 000</span><span>750</span><span>500</span><span>250</span><span>0</span></div>
              <div className="chart-area"><div className="grid-lines"><i></i><i></i><i></i><i></i><i></i></div>
                <svg viewBox="0 0 680 190" preserveAspectRatio="none" role="img" aria-label="Graphique de performance des livraisons">
                  <defs><linearGradient id="fillA" x1="0" x2="0" y1="0" y2="1"><stop offset="0%" stopColor="#6558d9" stopOpacity=".19"/><stop offset="100%" stopColor="#6558d9" stopOpacity="0"/></linearGradient></defs>
                  <path d="M0 145 C45 130 55 115 95 122 S150 92 190 105 S250 75 285 89 S350 58 380 74 S445 50 475 65 S535 35 570 49 S635 22 680 28 L680 190 L0 190Z" fill="url(#fillA)"/>
                  <path d="M0 145 C45 130 55 115 95 122 S150 92 190 105 S250 75 285 89 S350 58 380 74 S445 50 475 65 S535 35 570 49 S635 22 680 28" fill="none" stroke="#6558d9" strokeWidth="3" vectorEffect="non-scaling-stroke" strokeLinecap="round"/>
                  <path d="M0 168 C55 160 65 151 95 157 S155 137 190 145 S250 125 285 133 S350 110 380 122 S445 101 475 112 S535 91 570 100 S635 80 680 87" fill="none" stroke="#24a58a" strokeWidth="2.5" vectorEffect="non-scaling-stroke" strokeLinecap="round" strokeDasharray="5 5"/>
                </svg>
                <div className="x-labels"><span>04 déc.</span><span>05 déc.</span><span>06 déc.</span><span>07 déc.</span><span>08 déc.</span><span>09 déc.</span></div>
              </div>
            </div>
          </div>
          <div className="panel network-panel">
            <div className="panel-heading"><div><h2>Réseau des hubs</h2><p>État opérationnel des plateformes</p></div><button className="more-button">•••</button></div>
            <div className="hub-list">
              <Hub name="Casablanca" code="HUB-CAS" parcels="548 colis en traitement" percent={76} />
              <Hub name="Fès" code="HUB-FES" parcels="326 colis en traitement" percent={58} />
              <Hub name="Marrakech" code="HUB-MAR" parcels="219 colis en traitement" percent={43} />
            </div>
            <button className="text-link" onClick={() => selectPage('sorting')}>Voir les opérations des hubs <span>→</span></button>
          </div>
        </section>
        <section className="panel table-panel">
          <div className="panel-heading table-title"><div><h2>Dernières expéditions</h2><p>Vue rapide des colis récemment traités</p></div><div className="table-tools"><div className="search-box"><span>⌕</span><input value={query} onChange={e => setQuery(e.target.value)} placeholder="Rechercher un colis..." /></div><button className="outline-button" onClick={() => selectPage('shipments')}>Toutes les expéditions <span>→</span></button></div></div>
          <div className="table-wrap"><table><thead><tr><th>RÉFÉRENCE</th><th>MARCHAND</th><th>HUB D’ORIGINE</th><th>DESTINATION</th><th>DATE</th><th>STATUT</th><th></th></tr></thead>
            <tbody>{filtered.map(s => <tr key={s.id}><td className="ref-cell">{s.id}</td><td>{s.client}</td><td>{s.hub}</td><td>{s.destination}</td><td>{s.date}</td><td><span className={`status status-${s.tone}`}><i></i>{s.status}</span></td><td className="row-more">•••</td></tr>)}</tbody>
          </table>{filtered.length === 0 && <div className="empty-state">Aucune expédition ne correspond à votre recherche.</div>}</div>
        </section>
        <footer className="footer"><span>© 2026 SmartParcel · TMS Messagerie</span><span>Interface de démonstration · Données fictives</span></footer>
      </div> : <div className="page-content module-page">
        <div className="page-heading"><div><div className="eyebrow">MODULE OPÉRATIONNEL</div><h1>{currentModule.title}</h1><p>{currentModule.subtitle}</p></div><button className="primary-button" onClick={() => alert('Cette fonctionnalité sera développée dans la prochaine étape.')}>＋ Ajouter</button></div>
        <div className="module-banner"><div className="module-banner-icon">✦</div><div><b>{currentModule.process}</b><p>Ce module est prévu dans le périmètre fonctionnel du TMS. Les écrans et les actions seront développés progressivement.</p></div></div>
        <div className="module-columns"><section className="panel module-card"><h2>Fonctionnalités prévues</h2><p className="muted">Périmètre fonctionnel du module</p><ul className="task-list">{currentModule.tasks.map((task,i)=><li key={task}><span>{String(i+1).padStart(2,'0')}</span>{task}</li>)}</ul></section><section className="panel module-card"><h2>Réseau logistique</h2><p className="muted">Hubs principaux définis dans l’architecture</p><div className="simple-hubs"><Hub name="Casablanca" code="HUB-CAS" parcels="Hub principal" percent={76}/><Hub name="Fès" code="HUB-FES" parcels="Hub principal" percent={58}/><Hub name="Marrakech" code="HUB-MAR" parcels="Hub principal" percent={43}/></div></section></div>
        <footer className="footer"><span>© 2026 SmartParcel · TMS Messagerie</span><span>Module en construction</span></footer>
      </div>}
    </main>
  </div>;
}

function Kpi({title,value,change,note,icon,color}) {
  return <div className="kpi-card"><div className="kpi-top"><span>{title}</span><span className={`kpi-icon ${color}`}>{icon}</span></div><div className="kpi-value">{value}</div><div className="kpi-foot"><span className={change.startsWith('-') ? 'change down' : 'change'}>{change}</span><span>{note}</span></div></div>;
}
function Hub({name,code,parcels,percent}) {
  return <div className="hub-row"><div className="hub-symbol">⌂</div><div className="hub-info"><div className="hub-name">{name}<small>{code}</small></div><div className="hub-sub">{parcels}</div><div className="progress"><i style={{width:percent+'%'}}></i></div></div><b className="hub-percent">{percent}%</b></div>;
}
export default App;