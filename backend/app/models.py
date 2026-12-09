import enum, uuid
from datetime import datetime, timezone
from sqlalchemy import String, DateTime, Float, Integer, Boolean, ForeignKey, Text, Enum, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship
from .database import Base
def new_id(): return str(uuid.uuid4())
class ParcelStatus(str,enum.Enum):
 CREATED='CREATED'; AWAITING_PICKUP='AWAITING_PICKUP'; COLLECTED='COLLECTED'; AT_HUB='AT_HUB'; SORTED='SORTED'; IN_TRANSIT='IN_TRANSIT'; OUT_FOR_DELIVERY='OUT_FOR_DELIVERY'; DELIVERED='DELIVERED'; DELIVERY_FAILED='DELIVERY_FAILED'; RETURN_PENDING='RETURN_PENDING'; RETURNING='RETURNING'; RETURNED='RETURNED'; CANCELLED='CANCELLED'
class Hub(Base):
 __tablename__='hubs'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id)
 code:Mapped[str]=mapped_column(String(20),unique=True,index=True)
 name:Mapped[str]=mapped_column(String(120),index=True)
 city:Mapped[str]=mapped_column(String(120)); address:Mapped[str]=mapped_column(String(255),default='')
 capacity:Mapped[int]=mapped_column(Integer,default=0); sorting_capacity_per_hour:Mapped[int]=mapped_column(Integer,default=0); number_of_docks:Mapped[int]=mapped_column(Integer,default=0); is_active:Mapped[bool]=mapped_column(Boolean,default=True)
class Shipment(Base):
 __tablename__='shipments'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); reference:Mapped[str]=mapped_column(String(40),unique=True,index=True); merchant_name:Mapped[str]=mapped_column(String(160)); origin_hub_id:Mapped[str]=mapped_column(ForeignKey('hubs.id')); destination_hub_id:Mapped[str]=mapped_column(ForeignKey('hubs.id')); destination_city:Mapped[str]=mapped_column(String(120)); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc)); parcels:Mapped[list['Parcel']]=relationship(back_populates='shipment',cascade='all, delete-orphan')
class Parcel(Base):
 __tablename__='parcels'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); barcode:Mapped[str]=mapped_column(String(80),unique=True,index=True); shipment_id:Mapped[str]=mapped_column(ForeignKey('shipments.id',ondelete='CASCADE')); weight_kg:Mapped[float]=mapped_column(Float,default=0); length_cm:Mapped[float]=mapped_column(Float,default=0); width_cm:Mapped[float]=mapped_column(Float,default=0); height_cm:Mapped[float]=mapped_column(Float,default=0); status:Mapped[ParcelStatus]=mapped_column(Enum(ParcelStatus),default=ParcelStatus.CREATED); current_hub_id:Mapped[str|None]=mapped_column(ForeignKey('hubs.id'),nullable=True); created_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc)); shipment:Mapped[Shipment]=relationship(back_populates='parcels')
class PickupRequest(Base):
 __tablename__='pickup_requests'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); merchant_name:Mapped[str]=mapped_column(String(160)); address:Mapped[str]=mapped_column(String(255)); requested_date:Mapped[datetime]=mapped_column(DateTime); time_window:Mapped[str]=mapped_column(String(80),default=''); assigned_hub_id:Mapped[str]=mapped_column(ForeignKey('hubs.id')); status:Mapped[str]=mapped_column(String(30),default='REQUESTED'); notes:Mapped[str]=mapped_column(Text,default='')
class HubReceipt(Base):
 __tablename__='hub_receipts'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); hub_id:Mapped[str]=mapped_column(ForeignKey('hubs.id')); received_by:Mapped[str]=mapped_column(String(120),default='Agent'); status:Mapped[str]=mapped_column(String(30),default='IN_PROGRESS'); started_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc)); completed_at:Mapped[datetime|None]=mapped_column(DateTime,nullable=True)
class HubReceiptItem(Base):
 __tablename__='hub_receipt_items'; __table_args__=(UniqueConstraint('receipt_id','parcel_id',name='uq_receipt_parcel'),)
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); receipt_id:Mapped[str]=mapped_column(ForeignKey('hub_receipts.id',ondelete='CASCADE')); parcel_id:Mapped[str]=mapped_column(ForeignKey('parcels.id')); receipt_result:Mapped[str]=mapped_column(String(30),default='CONFORME'); notes:Mapped[str]=mapped_column(Text,default=''); scanned_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class HubTransfer(Base):
 __tablename__='hub_transfers'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); reference:Mapped[str]=mapped_column(String(40),unique=True,index=True); origin_hub_id:Mapped[str]=mapped_column(ForeignKey('hubs.id')); destination_hub_id:Mapped[str]=mapped_column(ForeignKey('hubs.id')); priority:Mapped[str]=mapped_column(String(20),default='NORMAL'); status:Mapped[str]=mapped_column(String(30),default='REQUESTED'); requested_departure:Mapped[datetime|None]=mapped_column(DateTime,nullable=True)
class DeliveryAttempt(Base):
 __tablename__='delivery_attempts'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); parcel_id:Mapped[str]=mapped_column(ForeignKey('parcels.id')); driver_name:Mapped[str]=mapped_column(String(120),default=''); attempt_number:Mapped[int]=mapped_column(Integer,default=1); result:Mapped[str]=mapped_column(String(20)); failure_reason:Mapped[str]=mapped_column(String(255),default=''); attempted_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class ProofOfDelivery(Base):
 __tablename__='proofs_of_delivery'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); attempt_id:Mapped[str]=mapped_column(ForeignKey('delivery_attempts.id'),unique=True); recipient_name:Mapped[str]=mapped_column(String(160)); confirmation_code:Mapped[str]=mapped_column(String(40),default=''); photo_url:Mapped[str]=mapped_column(String(500),default=''); delivered_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
class TrackingEvent(Base):
 __tablename__='tracking_events'
 id:Mapped[str]=mapped_column(String(36),primary_key=True,default=new_id); parcel_id:Mapped[str]=mapped_column(ForeignKey('parcels.id'),index=True); event_type:Mapped[str]=mapped_column(String(50)); hub_id:Mapped[str|None]=mapped_column(ForeignKey('hubs.id'),nullable=True); notes:Mapped[str]=mapped_column(Text,default=''); event_time:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc)); recorded_at:Mapped[datetime]=mapped_column(DateTime,default=lambda:datetime.now(timezone.utc))
