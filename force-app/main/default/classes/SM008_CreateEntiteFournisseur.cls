/**
 * @author TEAM TEST 
 * @date Création 
 * @description Class Used as a Service class for Creation of Entite du fournisseur 
 */ 
public class SM008_CreateEntiteFournisseur {
        
    public static  void  getCountryFromUser(list<Account> listSupplier)
    {
        string country=null ;
        string Nom = null;
        //string RecordType = null;
        List<User> Listuser=EM010_User.getListByIds(new Set<Id>{UserInfo.getUserId()});
        if (Listuser.size()>0){
            country=Listuser.get(0).Country__c;
        }
        for(Account account:listSupplier){
            Nom=account.Name;
           // RecordType=account.RecordTypeId;
          if(!ObjectUtils.isEmpty(country)){
            //account.Country__c=country;
            account.NomFournisseur__c=country + Nom ;
              //Doha
              if(account.RecordTypeId != EM001_Account.RT_ForeignSupplier && account.RecordTypeId != EM001_Account.RT_InterCompanySupplier){
                  account.BankCountry__c=country;
              }
          }
        }
    }
    
    public static void createEnititeFournisseur(list<Account> listSupplier){
        
        List<SupplierEntity__c> listEntiteFournisseurToInsert  = new   List<SupplierEntity__c>();
        Set<String> allPaysForAllAccounts= new Set<String>();
        List<Account> selectedAccounts = new List<Account>();
        Map< String, List<Entity__c> > mapByEntite = null;
        for(Account account:listSupplier){
            if(!String.isEmpty(account.Country__c)){
                allPaysForAllAccounts.add(account.Country__c);
                selectedAccounts.add(account);
            }
        }
        if(!allPaysForAllAccounts.isEmpty()){
            mapByEntite = EM018_Entity.getMapListByPays(allPaysForAllAccounts);
            for(Account supplier: selectedAccounts){
                
                if(mapByEntite.get(supplier.Country__c)!=null){
                    for(Entity__c entiteobj : mapByEntite.get(supplier.Country__c)){
                        SupplierEntity__c enititeFournisseur = new SupplierEntity__c();
                        enititeFournisseur.Supplier__c = supplier.Id;
                        enititeFournisseur.Entity__c = entiteobj.Id;
                        if(supplier.WHTCode__c != null){
                            enititeFournisseur.WHTCode__c = supplier.WHTCode__c;
                        }
                        
                        listEntiteFournisseurToInsert.add(enititeFournisseur);
                    } 
                }
            }
        }
        if(listEntiteFournisseurToInsert.size() > 0){
            insert  listEntiteFournisseurToInsert; 
        }
    }

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description update les infos liees a la retenu a ala source selon des conditions 
     */
    public static void updateEnititeFournisseur(Map<Id,Account> newMap ,Map<Id,Account> oldMap){
        List<SupplierEntity__c> listEntiteFournisseurToUpdate = new List<SupplierEntity__c>();
        Set<Id> accIds = new Set<Id>();
        for(Account acc : newMap.values()){
            if( acc.WHTCode__c != oldMap.get(acc.Id).WHTCode__c ){      
                accIds.add(acc.Id);
            } 
        }

        if(accIds.size()>0){
            Map<Id,List<SupplierEntity__c>> mapListEntFournisseurByAccId = EM038_SupplierEntity.getMapListSuppEntByAccIds(accIds);
            for(Id accId : mapListEntFournisseurByAccId.keySet()){
                Account oldAcc = oldMap.get(accId);
                Account newAcc = newMap.get(accId);
                for(SupplierEntity__c suppEnt : mapListEntFournisseurByAccId.get(accId)){
                    if(oldAcc.WHTCode__c == suppEnt.WHTCode__c ){
                        suppEnt.WHTCode__c = newAcc.WHTCode__c;

                        listEntiteFournisseurToUpdate.add(suppEnt);
                    }
                }
            }

            if(listEntiteFournisseurToUpdate.size()>0){
                ObjectUtils.updateByPassingValidation(listEntiteFournisseurToUpdate);
            }
        }
    }

    public static void handleBeforeUpdate(List<Account> listSupplier ,Map<Id,Account> oldMap){

        Set<Id> accIds = new Set<Id>();

        for(Account acc : listSupplier){
            //Verfier le currency
            if( oldMap.get(acc.Id).CurrencyIsoCode != acc.CurrencyIsoCode ){
                accIds.add(acc.Id);
            }
        }

        //Regle sur le currency de fournisseur : On peut pas la modifier si on a un contrat ou DA ou facture ou paiementTech lié au fournisseur
        Map<Id,Account> mapAccById = new Map<Id,Account>(EM001_Account.getListWithRelatedLists(accIds)); 
        
        for(Account acc : listSupplier ){
            Account oldAcc = oldMap.get(acc.Id);
            
            if( mapAccById.get(acc.Id) != null ){
                Account accRelated = mapAccById.get(acc.Id);
                if( 
                    (accRelated.Contrats__r != null && accRelated.Contrats__r.size()>0) || 
                    (accRelated.PurchaseOrders__r != null && accRelated.PurchaseOrders__r.size()>0) || 
                    (accRelated.Invoices__r != null && accRelated.Invoices__r.size()>0) || 
                    (accRelated.TechnicalPayments__r != null && accRelated.TechnicalPayments__r.size()>0) 
                ){
                    acc.addError(Label.SM008_CantUpdateCurrency);  
                }
            }

            //mettre le 'TECH_SendedToSap__c' false si il ya un changement de statut (valide ==> enCoursDeCreation) 
            if( oldAcc.Status__c == EM001_Account.STATUS_VALIDE && acc.Status__c == EM001_Account.STATUS_BEING_CREATED ){
                acc.TECH_SendedToSap__c = false;
            }
        }
    }
        
}