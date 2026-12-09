from datetime import datetime
from pydantic import BaseModel,ConfigDict,Field
from .models import ParcelStatus
class HubCreate(BaseModel):
 code:str=Field(min_length=2,max_length=20); name:str; city:str; address:str=''; capacity:int=0; sorting_capacity_per_hour:int=0; number_of_docks:int=0
class HubOut(HubCreate):
 id:str; is_active:bool; model_config=ConfigDict(from_attributes=True)
class ParcelCreate(BaseModel):
 reference:str; merchant_name:str; origin_hub_id:str; destination_hub_id:str; destination_city:str; barcode:str; weight_kg:float=Field(ge=0); length_cm:float=Field(default=0,ge=0); width_cm:float=Field(default=0,ge=0); height_cm:float=Field(default=0,ge=0)
class ParcelOut(BaseModel):
 id:str; barcode:str; shipment_id:str; weight_kg:float; status:ParcelStatus; current_hub_id:str|None; created_at:datetime; model_config=ConfigDict(from_attributes=True)
class StatusUpdate(BaseModel):
 status:ParcelStatus; hub_id:str|None=None; notes:str=''
class PickupCreate(BaseModel):
 merchant_name:str; address:str; requested_date:datetime; time_window:str=''; assigned_hub_id:str; notes:str=''
class TransferCreate(BaseModel):
 reference:str; origin_hub_id:str; destination_hub_id:str; priority:str='NORMAL'; requested_departure:datetime|None=None
class DeliveryAttemptCreate(BaseModel):
 parcel_id:str; driver_name:str=''; result:str; failure_reason:str=''; recipient_name:str=''; confirmation_code:str=''; photo_url:str=''
