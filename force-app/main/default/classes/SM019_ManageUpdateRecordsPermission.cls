/**
* @File Name        :  SM019_ManageUpdateRecordsPermission
* @Description      :  Service Manager 018 for update permission in all records.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Service Manager
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES   Création
* -------------------------------------------------------------------------------------
**/
public class SM019_ManageUpdateRecordsPermission {
    
    public static void validateUpdatePermission(List<SObject> newObj, Map<Id, SObject> oldMap, String sObjectApiName ,String parentRelationShip){
        
        if(PAD.bypassUpdatePermission) return;

        String statusField = ObjectUtils.getStatusFieldApiName(sObjectApiName);
        
        Map<Id, SObject> mapSObjectWithRelationShip = new Map<Id, SObject>();

        if(!String.isEmpty(parentRelationShip)){
            String fieldStatusApiName = parentRelationShip + '.' + statusField;
            String fieldTECHApprovalProcessStepsApiName 	= parentRelationShip + '.TECH_ApprovalProcessSteps__c';
            String fieldTECHApprovalsIDApiName 				= parentRelationShip + '.TECH_ApprovalsID__c';
            String fieldCountryApiName 						= parentRelationShip + '.Country__c';
            String fields = fieldStatusApiName + ',' + fieldTECHApprovalProcessStepsApiName + ',' + fieldTECHApprovalsIDApiName + ',' + fieldCountryApiName;
            mapSObjectWithRelationShip = new Map<Id, SObject>( ObjectUtils.getRecordById(sObjectApiName, fields ,oldMap.keySet()) );
        }
        
        for(SObject sObj : newObj){
            SObject oldSObj = oldMap.get(sObj.Id);
            String currentStatus = '';
            String techApprovalProcessSteps= '';
            String techApprovalsID= '';
            String country= '';
            if(String.isEmpty(parentRelationShip)){
                currentStatus = (String)sObj.get(statusField);
                techApprovalProcessSteps = (String)sObj.get('TECH_ApprovalProcessSteps__c');
                techApprovalsID = (String)sObj.get('TECH_ApprovalsID__c');
                country = (String)sObj.get('Country__c');
            }else{
                currentStatus = (String)mapSObjectWithRelationShip.get(sObj.Id).getSObject(parentRelationShip).get(statusField);
                techApprovalProcessSteps = (String)mapSObjectWithRelationShip.get(sObj.Id).getSObject(parentRelationShip).get('TECH_ApprovalProcessSteps__c');
                techApprovalsID = (String)mapSObjectWithRelationShip.get(sObj.Id).getSObject(parentRelationShip).get('TECH_ApprovalsID__c');
                country = (String)mapSObjectWithRelationShip.get(sObj.Id).getSObject(parentRelationShip).get('Country__c');
            }

             if ( currentStatus == ApprovalProcessActionsController.STATUS_ENCOURS_VALIDATION ){
                validateRecordUpdatePermission(sObj, oldSObj, techApprovalProcessSteps, techApprovalsID, country);
            
             }
            else if(currentStatus != ApprovalProcessActionsController.STATUS_ENCOURS_CREATION && currentStatus != EM002_PurchaseOrder.STATUS_DA_BEING_CREATED && currentStatus != EM002_PurchaseOrder.STATUS_DA_BEING_VALIDATED
                && currentStatus != EM002_PurchaseOrder.STATUS_DA_BEING_REJECTED){
                //debut-laila
                if( currentStatus == ApprovalProcessActionsController.STATUS_VALIDEE && sObj.getsObjectType() == Contract__c.sObjectType){
                    // autoriser les utilisateurs 'autorises a modifier a contract' à fermer le contrat apres validation
                    validateContractFormUpdatePermission((Contract__c)sObj, (Contract__c) oldSObj);

                }else{
                    sObj.addError( String.format(Label.SM019_CantUpdateStatusNotEqualInCreation, new List<String>{currentStatus}) );
                }
            }

        } 
    } 
    public static void validateRecordUpdatePermission(SObject newObj, SObject oldObj, String techApprovalProcessSteps, String techApprovalsID, String country ){
        String sObjectApiName = newObj.getSobjectType().getDescribe().getName();
        if(String.isEmpty(techApprovalProcessSteps)){
            newObj.addError(Label.SM019_CantUpdateStatusInPogressWithNoApprovals);
        }else{
            //Test If User|Group is CurrentUser
            if(String.isNotEmpty(techApprovalsID) && techApprovalsID.contains(UserInfo.getUserId())){
                //Get Role of current Approval
                WR001_GetApprovalMatrix matrix = (WR001_GetApprovalMatrix) JSON.deserialize(techApprovalProcessSteps, WR001_GetApprovalMatrix.class);
                WR001_GetApprovalMatrix.Step currentStep = matrix.getInProgressStep();
                String role = '';
                if(currentStep != null){
                    role = currentStep.role;
                }                
                //Get Fields in FieldSet permission
                String fieldSetName = country + '_' + role;
                Schema.FieldSet permissionFieldSet = ObjectUtils.getFieldSetByFSLabel(sObjectApiName, fieldSetName);
                if(permissionFieldSet == null){
                    newObj.addError(Label.SM019_CantUpdateStatusInPogressWithNoPermission);
                }else{
                    List<String> unauthorizedFields = new List<String>();
                    Map<String, String> changedFields = ObjectUtils.getChangedFieldsApiNames(sObjectApiName, newObj, oldObj);
                    List<Schema.FieldSetMember> fieldSetFields = permissionFieldSet.getFields();
                    List<String> fieldSetFieldsList = new List<String>();
                    for(Schema.FieldSetMember field : fieldSetFields){
                        fieldSetFieldsList.add(field.getFieldPath());
                    }
                    for(String changedField : changedFields.keySet()){
                        if(!fieldSetFieldsList.contains(changedField)){
                            unauthorizedFields.add(changedFields.get(changedField));
                        }
                    }
                    if(!unauthorizedFields.isEmpty()){
                        newObj.addError(String.format(Label.SM019_NotAllowedToModifyFields, new List<String>{unauthorizedFields.toString()}));                        
                    }
                }
            }else{
                newObj.addError(Label.SM019_CantUpdateUserNotCurrentApprover);
            }
        }
    }
    
    public static void validateOrderFormUpdatePermission(List<SObject> newObj ,Map<Id, SObject> oldMap){
        if(PAD.bypassUpdatePermission) return;
        // a revoir pour traiter les donnees em masse 
        // debut Laila
        OrderForm__c orderForm = (OrderForm__c)newObj[0];
        OrderForm__c oldOrderForm = (OrderForm__c)oldMap.values()[0];
		System.debug('---oldOrderForm'+oldOrderForm.IsPaid__c);
        Map<String, String> changedFields = ObjectUtils.getChangedFieldsApiNames(EM005_OrderForm.SOBJECT_API_NAME , newObj[0], oldMap.values()[0]);
       if(!(orderForm.recordTypeId == EM005_OrderForm.RT_BON_COMMANDE_CAISSE &&  oldOrderForm.IsPaid__c == false &&
       ((changedFields.size() == 4 &&  changedFields.containsKey('IsPaid__c') &&  changedFields.containsKey('PaidFor__c') &&  changedFields.containsKey('PaymentDate__c')
       && changedFields.containsKey('CIN__c') ) 
       	||(changedFields.size() == 2 &&  changedFields.containsKey('IsPaid__c') &&  changedFields.containsKey('PaymentDate__c')) 
       	||(changedFields.size() == 3 &&  changedFields.containsKey('IsPaid__c') &&  changedFields.containsKey('PaymentDate__c') &&  changedFields.containsKey('PaidFor__c') )
      	|| (changedFields.size() == 3 &&  changedFields.containsKey('IsPaid__c') && changedFields.containsKey('PaymentDate__c') && changedFields.containsKey('CIN__c') ) ))){
            newObj[0].addError(Label.SM019_CantUpdateBC);
        }
        //fin Laila
    }

   
      /**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - Autoriser les utilsateurs autorisés à modifier le contrat à  modifier le champs : fermer contrat
     * **************** et date fermeture  
	 */ 
        public static void validateContractFormUpdatePermission(Contract__c currentContract , Contract__c oldContract){
           // if(PAD.bypassUpdatePermission) return;
            Map<String, String> changedFields = ObjectUtils.getChangedFieldsApiNames(EM008_Contract.SOBJECT_API_NAME , currentContract , oldContract);
            Id currentUser = System.UserInfo.getUserId();
            if( currentContract.CloseContract__c == true && changedFields.size() == 2 &&  changedFields.containsKey('CloseContract__c') &&  changedFields.containsKey('ClosingDate__c') &&
             (currentContract.ContractUser1__c == currentUser  || currentContract.ContractUser2__c == currentUser || currentContract.ContractUser3__c == currentUser) ) {
               // ne rien faire car l'utilisateur a le droit de changer le champs :  CloseContract__c - ClosingDate__c
                return; 
            }else if(currentContract.CloseContract__c == true && changedFields.size() == 2 &&  changedFields.containsKey('CloseContract__c') &&  changedFields.containsKey('ClosingDate__c')){
                currentContract.addError(Label.SM019_NotAllowedToCloseContract);
            }else{
                currentContract.addError( String.format(Label.SM019_CantUpdateStatusNotEqualInCreation, new List<String>{currentContract.Status__c}) );
            }
        }

}