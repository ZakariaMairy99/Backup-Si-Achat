/** 
    * @author Team Test
    * @date Création 
    * @description : Test class for theService Update CloseDate field in Account 
    */ 
    
    public class SM013_UpdateCloseDate {
         private static final String STATUS_BLOQUE = EM001_Account.STATUS_BLOQUE;
        private static final String STATUS_BLACKLISTE = EM001_Account.STATUS_BLACKLISTE;
    
        public static  void  updateCloseDate(List<Account> ListSupplier ,map<Id,Account> oldMap ){
            Set<Id> accIds = new Set<Id>();
            for(Account acc : ListSupplier ){
            if( (acc.Status__c != oldMap.get(acc.Id).Status__c) && (acc.Status__c == STATUS_BLOQUE || acc.Status__c == STATUS_BLACKLISTE) ){      
                    accIds.add(acc.Id);
                }
             }
            List<Account> listAccountToUpdate = EM001_Account.getListByIds(accIds); 
            for(Account acc : listAccountToUpdate){
                acc.CloseDate__c = System.today();
            }
            if(listAccountToUpdate != null && listAccountToUpdate.size() >0){
                ObjectUtils.updateByPassingValidation(listAccountToUpdate);
            }     
        }
    
    }