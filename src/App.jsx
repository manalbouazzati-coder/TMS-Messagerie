import React, { useEffect, useMemo, useState } from 'react';
import { api } from './api';

const groups=[
 {section:'PILOTAGE',items:[['▦','Tableau de bord','dashboard'],['▣','Expéditions & colis','shipments']]},
 {section:'OPÉRATIONS',items:[['↗','Planification des tournées','planning'],['⌖','Ramassages','pickups'],['▤','Réception & tri au hub','sorting'],['⇄','Transferts inter-hubs','transfers'],['⌁','Livraisons & points relais','delivery'],['↩','Échecs & retours','returns']]},
 {section:'GESTION',items:[['♧','Sous-traitants & contrats','partners'],['◫','Facturation & reversement','finance']]}
];
const labels={dashboard:'Tableau de bord',shipments:'Expéditions & colis',planning:'Planification des tournées',pickups:'Ramassages',sorting:'Réception & tri au hub',transfers:'Transferts inter-hubs',delivery:'Livraisons & points relais',returns:'Échecs & retours',partners:'Sous-traitants & contrats',finance:'Facturation & reversement'};
const emptyParcel={reference:'',merchant_name:'',origin_hub_id:'',destination_hub_id:'',destination_city:'',barcode:'',weight_kg:'',length_cm:'',width_cm:'',height_cm:''};
function App(){
 const [active,setActive]=useState('dashboard'),[hubs,setHubs]=useState([]),[parcels,setParcels]=useState([]),[pickups,setPickups]=useState([]),[transfers,setTransfers]=useState([]),[stats,setStats]=useState(null);
 const [query,setQuery]=useState(''),[modal,setModal]=useState(''),[busy,setBusy]=useState(false),[error,setError]=useState(''),[notice,setNotice]=useState('');
 const [parcel,setParcel]=useState(emptyParcel),[pickup,setPickup]=useState({merchant_name:'',address:'',requested_date:'',time_window:'',assigned_hub_id:'',notes:''});
 const [transfer,setTransfer]=useState({reference:'',origin_hub_id:'',destination_hub_id:'',priority:'NORMAL',requested_departure:''});
 const [scanHub,setScanHub]=useState(''),[receiptId,setReceiptId]=useState(''),[barcode,setBarcode]=useState(''),[scanNotes,setScanNotes]=useState('');
 const [trackCode,setTrackCode]=useState(''),[trackEvents,setTrackEvents]=useState([]);
 const [mobileOpen,setMobileOpen]=useState(false),[apiOnline,setApiOnline]=useState(false);
 async function load(){
  try{
   await api.health();
   const [h,p,pk,t,d]=await Promise.all([api.hubs(),api.parcels(),api.pickups(),api.transfers(),api.dashboard()]);
   setHubs(h);setParcels(p);setPickups(pk);setTransfers(t);setStats(d);setApiOnline(true);setError('');
  }catch(e){
   setApiOnline(false);
   setError(e.message || 'Connexion API impossible. Vérifie le backend FastAPI et le port 8000.');
  }
 }
 useEffect(()=>{load()},[]);
 const filtered=useMemo(()=>parcels.filter(p=>(p.barcode+' '+p.status).toLowerCase().includes(query.toLowerCase())),[parcels,query]);
 async function submit(action){
  setBusy(true);setError('');setNotice('');
  try{await action();setModal('');setNotice('Opération enregistrée avec succès.');await load();}
  catch(e){setError(e.message||'Une erreur est survenue.');}
  finally{setBusy(false);}
 }
 async function createParcel(e){e.preventDefault();await submit(()=>api.createParcel({...parcel,weight_kg:Number(parcel.weight_kg),length_cm:Number(parcel.length_cm||0),width_cm:Number(parcel.width_cm||0),height_cm:Number(parcel.height_cm||0)}));setParcel(emptyParcel);}
 async function createPickup(e){e.preventDefault();await submit(()=>api.createPickup({...pickup,requested_date:new Date(pickup.requested_date).toISOString()}));}
 async function createTransfer(e){e.preventDefault();await submit(()=>api.createTransfer({...transfer,requested_departure:transfer.requested_departure?new Date(transfer.requested_departure).toISOString():null}));}
 async function startReceipt(){await submit(async()=>{const r=await api.createReceipt(scanHub);setReceiptId(r.id);setNotice('Réception ouverte. Tu peux scanner les colis.');});}
 async function doScan(e){e.preventDefault();await submit(()=>api.scan(receiptId,barcode,'CONFORME',scanNotes));setBarcode('');setScanNotes('');}
 async function searchTracking(e){e.preventDefault();try{const p=parcels.find(x=>x.barcode===trackCode);if(!p)throw new Error('Code-barres non trouvé.');setTrackEvents(await api.tracking(p.id));}catch(e){setError(e.message);}}
 const title=labels[active];
 return <div className="app-shell">
  <aside className="sidebar">
   <div className="brand"><div className="brand-mark">S</div><div><strong>smartparcel</strong><span>TRANSPORT MANAGEMENT</span></div></div>
   <div className="workspace"><span className="workspace-icon">⌂</span><div><b>Réseau national</b><small>{hubs.length||3} hubs configurés</small></div></div>
   <nav>{groups.map(g=><div className="nav-group" key={g.section}><div className="nav-label">{g.section}</div>{g.items.map(([ico,label,id])=><button key={id} onClick={()=>{setActive(id);setMobileOpen(false)}} className={'nav-item '+(active===id?'active':'')}><span className="nav-icon">{ico}</span><span>{label}</span></button>)}</div>)}</nav>
   <div className="sidebar-bottom"><div className="help-card"><div className="help-icon">?</div><div><b>Guide TMS</b><small>Processus métier SmartParcel</small></div></div><div className="profile"><div className="avatar">MB</div><div><b>Administrateur</b><small>Équipe exploitation</small></div></div></div>
  </aside>
  <main className="main">
   <header className="topbar"><div className="breadcrumb">SmartParcel <span>/</span> <b>{title}</b></div><div className="top-actions"><div className="system-status"><i style={{background:apiOnline?'#22a77a':'#d99b39'}}></i>{apiOnline?'API connectée':'Mode aperçu'}</div><div className="top-avatar">MB</div></div></header>
   <div className="page-content">
    <div className="page-heading"><div><div className="eyebrow">TMS · MODULE MESSAGERIE</div><h1>{title}</h1><p>{active==='dashboard'?'Suivi opérationnel des colis, hubs et flux de messagerie.':'Gestion des opérations conformément aux processus métier SmartParcel.'}</p></div>
     {active==='shipments'&&<button className="primary-button" onClick={()=>setModal('parcel')}>＋ Créer un colis</button>}
     {active==='pickups'&&<button className="primary-button" onClick={()=>setModal('pickup')}>＋ Nouvelle collecte</button>}
     {active==='transfers'&&<button className="primary-button" onClick={()=>setModal('transfer')}>＋ Ordre de transfert</button>}
    </div>
    {error&&<div className="alert error">{error}</div>}{notice&&<div className="alert success">{notice}</div>}
    {active==='dashboard'&&<><div className="date-strip">Vue opérationnelle · Réseau Casablanca – Fès – Marrakech · {apiOnline?'Données API':'Données indisponibles'}</div>
     <section className="kpi-grid"><Kpi title="Colis enregistrés" value={stats?.total_parcels??'—'} icon="▣" color="violet"/><Kpi title="En transit" value={stats?.in_transit??'—'} icon="⇄" color="blue"/><Kpi title="Livrés" value={stats?.delivered??'—'} icon="✓" color="green"/><Kpi title="Échecs livraison" value={stats?.delivery_failed??'—'} icon="!" color="orange"/></section>
     <section className="content-grid"><div className="panel network-panel"><div className="panel-heading"><div><h2>Réseau des hubs</h2><p>Hubs déclarés dans le référentiel</p></div></div>{hubs.length?hubs.map(h=><div className="hub-row" key={h.id}><div className="hub-symbol">⌂</div><div className="hub-info"><div className="hub-name">{h.name}<small>{h.code}</small></div><div className="hub-sub">{h.city} · Capacité {h.capacity||'non définie'}</div></div><b className="hub-percent">{h.is_active?'Actif':'Inactif'}</b></div>):<p className="muted">Aucun hub chargé. Initialiser les hubs depuis l'API.</p>}</div>
     <div className="panel network-panel"><div className="panel-heading"><div><h2>Cycle de vie d’un colis</h2><p>Statuts prévus dans l’architecture</p></div></div><div className="task-list"><li>CREATED · Colis déclaré</li><li>AWAITING_PICKUP · En attente de collecte</li><li>COLLECTED · Collecté</li><li>AT_HUB / SORTED · Réceptionné et trié</li><li>IN_TRANSIT · En transfert</li><li>OUT_FOR_DELIVERY · En livraison</li><li>DELIVERED / DELIVERY_FAILED</li></div></div></section>
     <DataTable title="Derniers colis" rows={parcels.slice(0,6).map(p=>[p.barcode,p.status,p.weight_kg+' kg',p.created_at?.slice(0,10)])} headers={['CODE-BARRES','STATUT','POIDS','CRÉATION']}/>
    </>}
    {active==='shipments'&&<><div className="search-box"><span>⌕</span><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Rechercher par code-barres ou statut..."/></div><DataTable title="Colis enregistrés" headers={['CODE-BARRES','STATUT','POIDS','HUB ACTUEL','DATE']} rows={filtered.map(p=>[p.barcode,p.status,p.weight_kg+' kg',hubs.find(h=>h.id===p.current_hub_id)?.name||'—',p.created_at?.slice(0,10)])}/></>}
    {active==='pickups'&&<DataTable title="Demandes de collecte" headers={['MARCHAND','ADRESSE','DATE','CRÉNEAU','STATUT']} rows={pickups.map(p=>[p.merchant_name,p.address,p.requested_date?.slice(0,10),p.time_window,p.status])}/>}
    {active==='transfers'&&<DataTable title="Ordres de transfert" headers={['RÉFÉRENCE','ORIGINE','DESTINATION','PRIORITÉ','STATUT']} rows={transfers.map(t=>[t.reference,hubs.find(h=>h.id===t.origin_hub_id)?.name||'—',hubs.find(h=>h.id===t.destination_hub_id)?.name||'—',t.priority,t.status])}/>}
    {active==='sorting'&&<div className="panel module-card"><h2>Réception et scan au hub</h2><p className="muted">Ouvrir une session de réception, puis scanner chaque code-barres. Les scans génèrent un événement AT_HUB.</p><div className="form-grid"><label>Hub de réception<select value={scanHub} onChange={e=>setScanHub(e.target.value)}><option value="">Sélectionner un hub</option>{hubs.map(h=><option value={h.id} key={h.id}>{h.name}</option>)}</select></label><button className="primary-button" disabled={!scanHub||busy} onClick={startReceipt}>Ouvrir une réception</button></div>{receiptId&&<form onSubmit={doScan} className="form-grid"><label>Code-barres<input value={barcode} onChange={e=>setBarcode(e.target.value)} required placeholder="Scanner ou saisir le code"/></label><label>Observation<input value={scanNotes} onChange={e=>setScanNotes(e.target.value)} placeholder="Optionnel"/></label><button className="primary-button" disabled={busy}>Enregistrer le scan</button><small>Session active : {receiptId.slice(0,8)}</small></form>}</div>}
    {active==='delivery'&&<div className="panel module-card"><h2>Suivi et preuve de livraison</h2><p className="muted">Rechercher un colis par code-barres pour consulter son historique.</p><form className="form-grid" onSubmit={searchTracking}><label>Code-barres<input value={trackCode} onChange={e=>setTrackCode(e.target.value)} required placeholder="Ex. SP-000001"/></label><button className="primary-button">Consulter le tracking</button></form>{trackEvents.length>0&&<div className="event-list">{trackEvents.map(ev=><div className="event" key={ev.id}><b>{ev.event_type}</b><span>{ev.notes}</span><small>{new Date(ev.event_time).toLocaleString('fr-FR')}</small></div>)}</div>}</div>}
    {['planning','returns','partners','finance'].includes(active)&&<div className="panel module-card"><h2>{title}</h2><p className="muted">Ce processus est défini dans le diagramme métier. Son écran détaillé sera développé dans la phase suivante, après validation des modules P1.</p><div className="module-banner"><div className="module-banner-icon">i</div><div><b>Fonctionnalité planifiée</b><p>Les modules avancés ne sont pas simulés comme s'ils étaient déjà opérationnels.</p></div></div></div>}
    <footer className="footer"><span>© SmartParcel · TMS Messagerie</span><span>{apiOnline?'Connecté à FastAPI':'Démarrer backend pour activer les opérations'}</span></footer>
   </div>
  </main>
  {modal&&<div className="modal-backdrop" onClick={()=>setModal('')}><div className="modal-card" onClick={e=>e.stopPropagation()}><button className="modal-close" onClick={()=>setModal('')}>×</button>
   {modal==='parcel'&&<form onSubmit={createParcel}><h2>Créer une expédition / colis</h2><p>Référence, marchand, hubs et caractéristiques du colis.</p><div className="form-grid two"><Field label="Référence expédition" value={parcel.reference} onChange={v=>setParcel({...parcel,reference:v})}/><Field label="Marchand" value={parcel.merchant_name} onChange={v=>setParcel({...parcel,merchant_name:v})}/><label>Hub origine<select required value={parcel.origin_hub_id} onChange={e=>setParcel({...parcel,origin_hub_id:e.target.value})}><option value="">Choisir</option>{hubs.map(h=><option key={h.id} value={h.id}>{h.name}</option>)}</select></label><label>Hub destination<select required value={parcel.destination_hub_id} onChange={e=>setParcel({...parcel,destination_hub_id:e.target.value})}><option value="">Choisir</option>{hubs.map(h=><option key={h.id} value={h.id}>{h.name}</option>)}</select></label><Field label="Ville destination" value={parcel.destination_city} onChange={v=>setParcel({...parcel,destination_city:v})}/><Field label="Code-barres unique" value={parcel.barcode} onChange={v=>setParcel({...parcel,barcode:v})}/><Field label="Poids (kg)" type="number" value={parcel.weight_kg} onChange={v=>setParcel({...parcel,weight_kg:v})}/><Field label="Longueur (cm)" type="number" value={parcel.length_cm} onChange={v=>setParcel({...parcel,length_cm:v})}/></div><button className="primary-button" disabled={busy}>Créer le colis</button></form>}
   {modal==='pickup'&&<form onSubmit={createPickup}><h2>Nouvelle demande de collecte</h2><div className="form-grid"><Field label="Marchand" value={pickup.merchant_name} onChange={v=>setPickup({...pickup,merchant_name:v})}/><Field label="Adresse" value={pickup.address} onChange={v=>setPickup({...pickup,address:v})}/><Field label="Date souhaitée" type="datetime-local" value={pickup.requested_date} onChange={v=>setPickup({...pickup,requested_date:v})}/><Field label="Créneau" value={pickup.time_window} onChange={v=>setPickup({...pickup,time_window:v})}/><label>Hub responsable<select required value={pickup.assigned_hub_id} onChange={e=>setPickup({...pickup,assigned_hub_id:e.target.value})}><option value="">Choisir</option>{hubs.map(h=><option key={h.id} value={h.id}>{h.name}</option>)}</select></label><button className="primary-button" disabled={busy}>Enregistrer la collecte</button></div></form>}
   {modal==='transfer'&&<form onSubmit={createTransfer}><h2>Créer un ordre de transfert</h2><div className="form-grid"><Field label="Référence" value={transfer.reference} onChange={v=>setTransfer({...transfer,reference:v})}/><label>Hub origine<select required value={transfer.origin_hub_id} onChange={e=>setTransfer({...transfer,origin_hub_id:e.target.value})}><option value="">Choisir</option>{hubs.map(h=><option key={h.id} value={h.id}>{h.name}</option>)}</select></label><label>Hub destination<select required value={transfer.destination_hub_id} onChange={e=>setTransfer({...transfer,destination_hub_id:e.target.value})}><option value="">Choisir</option>{hubs.map(h=><option key={h.id} value={h.id}>{h.name}</option>)}</select></label><label>Priorité<select value={transfer.priority} onChange={e=>setTransfer({...transfer,priority:e.target.value})}><option>NORMAL</option><option>HIGH</option><option>URGENT</option></select></label><button className="primary-button" disabled={busy}>Créer le transfert</button></div></form>}
  </div></div>}
 </div>;
}
function Field({label,value,onChange,type='text'}){return <label>{label}<input type={type} value={value} onChange={e=>onChange(e.target.value)} required/></label>}
function Kpi({title,value,icon,color}){return <div className="kpi-card"><div className="kpi-top"><span>{title}</span><span className={'kpi-icon '+color}>{icon}</span></div><div className="kpi-value">{value}</div><div className="kpi-foot"><span>Valeur issue de l’API</span></div></div>}
function DataTable({title,headers,rows}){return <section className="panel table-panel"><div className="panel-heading"><div><h2>{title}</h2><p>{rows.length} enregistrement(s)</p></div></div><div className="table-wrap"><table><thead><tr>{headers.map(h=><th key={h}>{h}</th>)}</tr></thead><tbody>{rows.map((r,i)=><tr key={i}>{r.map((v,j)=><td key={j}>{v}</td>)}</tr>)}</tbody></table>{!rows.length&&<div className="empty-state">Aucune donnée à afficher pour le moment.</div>}</div></section>}
export default App;
