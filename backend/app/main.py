from fastapi import FastAPI,Depends,HTTPException
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from .database import Base,engine,get_db
from . import models,schemas
Base.metadata.create_all(bind=engine)
app=FastAPI(title='SmartParcel TMS API',version='0.1.0',description='API du module Messagerie.')
app.add_middleware(CORSMiddleware,allow_origins=['http://localhost:5173'],allow_origin_regex=r'https://.*\.app\.github\.dev',allow_credentials=True,allow_methods=['*'],allow_headers=['*'])
# Initialisation du réseau de démonstration défini dans l'architecture.
def seed_hubs():
 db=next(get_db())
 try:
  defaults=[('HUB-CAS','Casablanca','Casablanca'),('HUB-FES','Fès','Fès'),('HUB-MAR','Marrakech','Marrakech')]
  for code,name,city in defaults:
   if not db.query(models.Hub).filter_by(code=code).first():
    db.add(models.Hub(code=code,name=name,city=city,capacity=0,sorting_capacity_per_hour=0,number_of_docks=0))
  db.commit()
 finally: db.close()
seed_hubs()

@app.get('/health')
def health(): return {'status':'ok','service':'tms-messagerie'}
@app.get('/api/dashboard')
def dashboard(db:Session=Depends(get_db)):
 return {'total_parcels':db.query(models.Parcel).count(),'delivered':db.query(models.Parcel).filter_by(status=models.ParcelStatus.DELIVERED).count(),'in_transit':db.query(models.Parcel).filter_by(status=models.ParcelStatus.IN_TRANSIT).count(),'delivery_failed':db.query(models.Parcel).filter_by(status=models.ParcelStatus.DELIVERY_FAILED).count(),'hubs':db.query(models.Hub).filter_by(is_active=True).count()}
@app.get('/api/hubs',response_model=list[schemas.HubOut])
def hubs(db:Session=Depends(get_db)): return db.query(models.Hub).order_by(models.Hub.name).all()
@app.post('/api/hubs',response_model=schemas.HubOut,status_code=201)
def create_hub(data:schemas.HubCreate,db:Session=Depends(get_db)):
 if db.query(models.Hub).filter_by(code=data.code).first(): raise HTTPException(409,'Code hub déjà utilisé.')
 item=models.Hub(**data.model_dump()); db.add(item); db.commit(); db.refresh(item); return item
@app.get('/api/parcels',response_model=list[schemas.ParcelOut])
def parcels(q:str='',db:Session=Depends(get_db)):
 query=db.query(models.Parcel)
 if q: query=query.filter(models.Parcel.barcode.ilike(f'%{q}%'))
 return query.order_by(models.Parcel.created_at.desc()).limit(250).all()
@app.post('/api/parcels',response_model=schemas.ParcelOut,status_code=201)
def create_parcel(data:schemas.ParcelCreate,db:Session=Depends(get_db)):
 for hid in (data.origin_hub_id,data.destination_hub_id):
  if not db.get(models.Hub,hid): raise HTTPException(404,'Hub introuvable.')
 if db.query(models.Shipment).filter_by(reference=data.reference).first(): raise HTTPException(409,'Référence expédition déjà utilisée.')
 if db.query(models.Parcel).filter_by(barcode=data.barcode).first(): raise HTTPException(409,'Code-barres déjà utilisé.')
 shipment=models.Shipment(reference=data.reference,merchant_name=data.merchant_name,origin_hub_id=data.origin_hub_id,destination_hub_id=data.destination_hub_id,destination_city=data.destination_city); db.add(shipment); db.flush()
 parcel=models.Parcel(barcode=data.barcode,shipment_id=shipment.id,weight_kg=data.weight_kg,length_cm=data.length_cm,width_cm=data.width_cm,height_cm=data.height_cm,status=models.ParcelStatus.CREATED,current_hub_id=data.origin_hub_id); db.add(parcel); db.flush()
 db.add(models.TrackingEvent(parcel_id=parcel.id,event_type='CREATED',hub_id=data.origin_hub_id,notes='Colis créé')); db.commit(); db.refresh(parcel); return parcel
@app.patch('/api/parcels/{parcel_id}/status',response_model=schemas.ParcelOut)
def update_status(parcel_id:str,data:schemas.StatusUpdate,db:Session=Depends(get_db)):
 parcel=db.get(models.Parcel,parcel_id)
 if not parcel: raise HTTPException(404,'Colis introuvable.')
 if data.status==models.ParcelStatus.DELIVERY_FAILED and not data.notes.strip(): raise HTTPException(422,'Le motif d’échec est obligatoire (RG-M10).')
 if data.status==models.ParcelStatus.DELIVERED and not db.query(models.ProofOfDelivery).join(models.DeliveryAttempt).filter(models.DeliveryAttempt.parcel_id==parcel.id).first(): raise HTTPException(422,'Une preuve de livraison est requise (RG-M11).')
 if data.hub_id and not db.get(models.Hub,data.hub_id): raise HTTPException(404,'Hub introuvable.')
 parcel.status=data.status
 if data.hub_id: parcel.current_hub_id=data.hub_id
 db.add(models.TrackingEvent(parcel_id=parcel.id,event_type=data.status.value,hub_id=data.hub_id or parcel.current_hub_id,notes=data.notes)); db.commit(); db.refresh(parcel); return parcel
@app.get('/api/parcels/{parcel_id}/tracking')
def tracking(parcel_id:str,db:Session=Depends(get_db)):
 if not db.get(models.Parcel,parcel_id): raise HTTPException(404,'Colis introuvable.')
 return db.query(models.TrackingEvent).filter_by(parcel_id=parcel_id).order_by(models.TrackingEvent.event_time).all()
@app.get('/api/pickups')
def pickups(db:Session=Depends(get_db)): return db.query(models.PickupRequest).order_by(models.PickupRequest.requested_date.desc()).all()
@app.post('/api/pickups',status_code=201)
def create_pickup(data:schemas.PickupCreate,db:Session=Depends(get_db)):
 if not db.get(models.Hub,data.assigned_hub_id): raise HTTPException(404,'Hub introuvable.')
 item=models.PickupRequest(**data.model_dump()); db.add(item); db.commit(); db.refresh(item); return item
@app.post('/api/receipts',status_code=201)
def create_receipt(hub_id:str,received_by:str='Agent de hub',db:Session=Depends(get_db)):
 if not db.get(models.Hub,hub_id): raise HTTPException(404,'Hub introuvable.')
 item=models.HubReceipt(hub_id=hub_id,received_by=received_by); db.add(item); db.commit(); db.refresh(item); return item
@app.post('/api/receipts/{receipt_id}/scan')
def scan(receipt_id:str,barcode:str,result:str='CONFORME',notes:str='',db:Session=Depends(get_db)):
 receipt=db.get(models.HubReceipt,receipt_id); parcel=db.query(models.Parcel).filter_by(barcode=barcode).first()
 if not receipt or not parcel: raise HTTPException(404,'Réception ou colis introuvable.')
 item=models.HubReceiptItem(receipt_id=receipt.id,parcel_id=parcel.id,receipt_result=result,notes=notes); parcel.status=models.ParcelStatus.AT_HUB; parcel.current_hub_id=receipt.hub_id; db.add(item); db.add(models.TrackingEvent(parcel_id=parcel.id,event_type='AT_HUB',hub_id=receipt.hub_id,notes=f'Scan réception: {result}. {notes}')); db.commit(); return {'message':'Scan enregistré','parcel_id':parcel.id}
@app.get('/api/transfers')
def transfers(db:Session=Depends(get_db)): return db.query(models.HubTransfer).all()
@app.post('/api/transfers',status_code=201)
def create_transfer(data:schemas.TransferCreate,db:Session=Depends(get_db)):
 if data.origin_hub_id==data.destination_hub_id: raise HTTPException(422,'Les hubs origine et destination doivent être différents (RG-M07).')
 if not db.get(models.Hub,data.origin_hub_id) or not db.get(models.Hub,data.destination_hub_id): raise HTTPException(404,'Hub introuvable.')
 item=models.HubTransfer(**data.model_dump()); db.add(item); db.commit(); db.refresh(item); return item
@app.get('/api/delivery-attempts')
def attempts(db:Session=Depends(get_db)): return db.query(models.DeliveryAttempt).order_by(models.DeliveryAttempt.attempted_at.desc()).all()
@app.post('/api/delivery-attempts',status_code=201)
def create_attempt(data:schemas.DeliveryAttemptCreate,db:Session=Depends(get_db)):
 parcel=db.get(models.Parcel,data.parcel_id)
 if not parcel: raise HTTPException(404,'Colis introuvable.')
 if data.result=='FAILED' and not data.failure_reason.strip(): raise HTTPException(422,'Motif d’échec obligatoire.')
 attempt=models.DeliveryAttempt(parcel_id=parcel.id,driver_name=data.driver_name,result=data.result,failure_reason=data.failure_reason); db.add(attempt); db.flush()
 if data.result=='DELIVERED':
  db.add(models.ProofOfDelivery(attempt_id=attempt.id,recipient_name=data.recipient_name or 'Destinataire',confirmation_code=data.confirmation_code,photo_url=data.photo_url)); parcel.status=models.ParcelStatus.DELIVERED; event='DELIVERED'; notes='Livraison confirmée avec preuve'
 else: parcel.status=models.ParcelStatus.DELIVERY_FAILED; event='DELIVERY_FAILED'; notes=data.failure_reason
 db.add(models.TrackingEvent(parcel_id=parcel.id,event_type=event,hub_id=parcel.current_hub_id,notes=notes)); db.commit(); return {'attempt_id':attempt.id,'parcel_status':parcel.status.value}
