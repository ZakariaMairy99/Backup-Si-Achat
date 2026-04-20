/**
* @File Name        :  SM022_ObjectClone
* @Description      :  SM022 : Gestion du clonage des objets.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/

public with sharing class SM022_ObjectClone {
    
    @AuraEnabled(cacheable=false)
    
    public static Id getFieldsBySet(Id recordId) 
    {
        System.debug('mmm here 17');
        String clone=String.valueOf(recordId.getsobjecttype());

        System.debug('mmm here');
        
        CloneMatrix__mdt cln = EM033_CloneMatrixMdt.getRecordByObjParent(clone); 
        
        System.debug('testig cln '+cln);
        String child=cln.ObjectChild__c;
        String ALL_FIELDSParent = DM000_sObjectDescriber.constructFieldListForQueryFrom(clone);
        String ALL_FIELDSChild = DM000_sObjectDescriber.constructFieldListForQueryFrom(child);
        
        string profileName = ObjectUtils.getprofileName();
        string country=null ;
        List<User> Listuser=EM010_User.getListByIds(new Set<Id>{UserInfo.getUserId()});
        if (Listuser.size()>0){
            country=Listuser.get(0).Country__c;
        }
        
        SObject obj = ObjectUtils.getRecordById(clone,ALL_FIELDSParent , new Set<Id>{recordId}).get(0);       
        if(clone == EM008_Contract.SOBJECT_API_NAME){
            Contract__c contrat=(Contract__c)obj;
            contrat.ContractVersion__c=null;
            contrat.ContractVersionNumber__c = 1;
            contrat.InitialContract__c = null;
            contrat.TECH_IsClosed__c = false;
            obj=contrat;

        }
        
        SObject obj2 = obj.clone(false,false,true,true);
        obj2.put('TECH_ApprovalsID__c','');
        obj2.put('TECH_ApprovalProcessSteps__c','');
        
        if (clone==EM002_PurchaseOrder.SOBJECT_API_NAME  ){
            PurchaseOrder__c pch =(PurchaseOrder__c)obj;
            if (pch.RecordTypeId==EM002_PurchaseOrder.RT_HORS_CATALOGUE  && profileName != 'SI_Achat_Achat' && country == 'MA'){
                obj2.put('RecordTypeId',EM002_PurchaseOrder.RT_ENTETE_DEMANDE_ACHAT);
                obj2.put('Status__c',EM002_PurchaseOrder.STATUS_DA_BEING_CREATED);
                obj2.put('ProprietaireBudget__c','');
            }else{
                
                obj2.put('Status__c',EM002_PurchaseOrder.STATUS_BEING_CREATED);

            }

        }
        else obj2.put('Status__c',EM008_Contract.APPROAVAL_STATUS_BEING_CREATED);
        // debut laila
        // bypassInsertLinePermission = true pour qu'il n'y aura pas d'insertion auto des lignes : le cas de decompte
        PAD.bypassInsertLinePermission = true;
        insert obj2;
        // fin laila

        List<SObject> objChList =  DM000_sObjectDescriber.getRecordsByFiltredFieldId(child, ALL_FIELDSChild, clone , new Set<Id>{recordId});
        List<SObject> listChilds = new List<SObject>();
        for(Sobject objCh : objChList){
            SObject objIn = objCh.clone(false,false,true,true);
            if(clone==EM002_PurchaseOrder.SOBJECT_API_NAME ){
                
                Date d = (Date)objIn.get('DesiredDeliveryDate__c') ;
                Date today =Date.today();
                if (d<today)
                {
                    objIn.put('DesiredDeliveryDate__c',System.today()); 
                }
            }
            // debut Laila
            if(child == EM009_ContractLine.SOBJECT_API_NAME &&  objIn.get('RecordTypeId') == EM009_ContractLine.MILESTONE_RECORDTYPE_ID){
                objIn.put('Status__c', EM009_ContractLine.STATUS_ENCOURS); 

             }
             // fin Laila

            objIn.put(clone, obj2.Id);
            listChilds.add(objIn);
        }
        insert listChilds;
        PAD.bypassInsertLinePermission = false;
        
        return obj2.Id ; 
        
    }
}