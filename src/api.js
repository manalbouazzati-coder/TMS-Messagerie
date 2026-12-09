const codespaceApi = () => {
  const host = window.location.hostname;
  if (host.endsWith('.app.github.dev')) {
    return `https://${host.replace(/-\d+\.app\.github\.dev$/, '-8000.app.github.dev')}`;
  }
  return 'http://localhost:8000';
};
const API = window.location.hostname.endsWith('.app.github.dev')
  ? codespaceApi()
  : (import.meta.env.VITE_API_URL || codespaceApi());
async function request(path, options={}) {
  let response;
  try {
    response = await fetch(API + path, {
      ...options,
      headers: { 'Content-Type':'application/json', ...(options.headers||{}) }
    });
  } catch (error) {
    throw new Error(`Connexion impossible vers ${API}${path}. Vérifie que le port 8000 est démarré et accessible.`);
  }
  const payload = await response.json().catch(()=>({detail:'Réponse serveur invalide'}));
  if (!response.ok) throw new Error(`${path} — HTTP ${response.status}: ${payload.detail || 'Erreur API'}`);
  return payload;
}
export const api = {
  health:()=>request('/health'),
  dashboard:()=>request('/api/dashboard'),
  hubs:()=>request('/api/hubs'),
  parcels:(q='')=>request('/api/parcels?q='+encodeURIComponent(q)),
  createParcel:(data)=>request('/api/parcels',{method:'POST',body:JSON.stringify(data)}),
  pickups:()=>request('/api/pickups'),
  createPickup:(data)=>request('/api/pickups',{method:'POST',body:JSON.stringify(data)}),
  transfers:()=>request('/api/transfers'),
  createTransfer:(data)=>request('/api/transfers',{method:'POST',body:JSON.stringify(data)}),
  attempts:()=>request('/api/delivery-attempts'),
  createAttempt:(data)=>request('/api/delivery-attempts',{method:'POST',body:JSON.stringify(data)}),
  createReceipt:(hubId)=>request('/api/receipts?hub_id='+encodeURIComponent(hubId),{method:'POST'}),
  scan:(receiptId,barcode,result='CONFORME',notes='')=>request('/api/receipts/'+receiptId+'/scan?'+new URLSearchParams({barcode,result,notes}),{method:'POST'}),
  tracking:(parcelId)=>request('/api/parcels/'+parcelId+'/tracking')
};
