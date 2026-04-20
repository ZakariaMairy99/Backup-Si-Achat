/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description Entity manager pour gérer les contrat
 */ 
public with sharing class EM008_Contract{
	public static final String SOBJECT_API_NAME = 'Contract__c';
	public static final String APPROAVAL_STATUS_BEING_CREATED = 'En cours de création';
	public static final String APPROAVAL_STATUS_BEING_APPROVED = 'En cours de validation';
	public static final String APPROAVAL_STATUS_APPROVED = 'Validé(e)';
	public static final String APPROAVAL_STATUS_REJECTED = 'Rejeté(e)';
	public static final String STATUS_ACTIVE = 'Actif';
	public static final String STATUS_EXPIRED = 'Expiré';
	public static final String STATUS_CLOSED = 'Fermé';
	public static final String STATUS_FUTURE = 'Futur';
  	public static final String STATUS_FIELD_API_NAME = 'Status__c';
	public final static String  MILESTONE_RECORD_TYPE_DEV_NAME='Contrat_avec_jalons';
	public final static String  PRICINGCONDITIONS_RECORD_TYPE_DEV_NAME='Contrat_avec_conditions_tarifaires';
	public final static String  DECOMPTE_RECORD_TYPE_DEV_NAME='Contrat_avec_decomptes';
	public final static String  CONTRAT_BASE_INVOICE_RECORD_TYPE_DEV_NAME='ContractBaseInvoice';
	public final static String 	FIELDSET_NAME='FieldSetContract';
	public final static Id MILESTONE_RECORDTYPE_ID =	ObjectUtils.recordTypeIdByDevName(SOBJECT_API_NAME  , MILESTONE_RECORD_TYPE_DEV_NAME);
	public final static Id PRICINGCONDITIONS_RECORDTYPE_ID=	ObjectUtils.recordTypeIdByDevName( SOBJECT_API_NAME, PRICINGCONDITIONS_RECORD_TYPE_DEV_NAME);
	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 10/07/2020
	 * @description permet d'avoir une liste des contrats en passant un ensemble des Id
	 * @param  List<Id> recordIds : liste des Id de contrat
	 * @return List<Contract__c>  - un eliste des contrats
	 * @ date modification 21/07/2020 => utilisation de Set<Id> au lieu des List<String>
	 */
	public static List<Contract__c> getListByIds(Set<Id> recordIds){
		List<Contract__c> contracts = new List<Contract__c>();
		if (!recordIds.isEmpty()){
			contracts = DM008_Contract.getListByIds(recordIds);
		}
		return contracts;
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description -
	 */
	public static String getRenewalBatchQuery(String Status){
		return DM008_Contract.getRenewalBatchQuery(Status);
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description permet d'avoir les Ids des contrat sous forme d'un ensemble  des Id
	 * @param  List<Id> recordIds : liste des Id de contrat
	 * @return List<Contract__c>  - une liste des contrats
	 */
	public static Set<Id> getRecordsIds(List<Contract__c> records){
		 // a revoir

		Set<Id> recordIds = new Set<Id>();
		for (Contract__c contract : records){
			recordIds.add((String)contract.Id);
		}

		return recordIds;
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description permet d'avoir les Ids des utilisateurs ayant le droit de modifier le contrat
	 * @param  recordId - Id du contrat
	 * @return  List<Id>   - une liste des Ids des utilisateurs
	 *=> utilisation de Id au niveau des params au lieu de String
	 */
	public static Map<Id, List<Id>> getAllowedUsersByContractIds(Set<Id> recordIds){
		 // to bulkify
		List<Contract__c> contract = new List<Contract__c>();
		List<Id> usersModContractIds = new List<Id>();
		Map<Id, List<Id>> usersMap = new Map<Id, List<Id>>();

		contract = DM008_Contract.getListByIds(recordIds);
		if (!contract.isEmpty() ){
			for (Integer i = 0; i < contract.size(); i++){
				usersModContractIds.clear();
				usersModContractIds.add(contract[i].ContractUser1__c);
				usersModContractIds.add(contract[i].ContractUser2__c);
				usersModContractIds.add(contract[i].ContractUser3__c);
				usersMap.put(contract[i].Id, usersModContractIds);
			}
			return usersMap;
		}

		return null;
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description - get all versions of a contract
	 * @param Set<Id>- un ensemble des Id des contrats
	 * @return   List<Contract__c> - list of versions
	 */
	public static List<Contract__c> geVersionListByIds(Set<Id> recordIds){
		return DM008_Contract.geVersionListByIds(recordIds);
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @date Modification
	 * @description permet d'avoir un
	 * @param  recordIds - Set d'Id du contrat
	 * @return Map<Id,String>  - Map d Id et valeur de status
	 */
	public static Map<Id, String> getMaptStatusById(Set<Id> recordIds){
		List<Contract__c> contracts = new List<Contract__c>();
		Map<Id, String> contractStatus = new Map<Id, String>();
		contracts = DM008_Contract.getListByIds(recordIds);
		if (contracts.size()>0){
			for (Contract__c contract : contracts){
				contractStatus.put(contract.Id, contract.ContractStatus__c);
			}
			return contractStatus;
		}
		return null;
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description methode qui retourne le nombre total des versions du contrat
	 * @param Set<Id> - ensemble des Id des contrats
	 * @return le nombre  des contrat
	 */
	public static Integer countVersionByIds(Set<Id> recordIds){
		return DM008_Contract.countVersionByIds(recordIds);
	}

	/**
	 * @author D&A TECHNOLOGIES
	 * @date Création 
	 * @description methode qui retourne le nombre total des versions du contrat
	 * @param Set<Id> - ensemble des Id des contrats
	 * @return le nombre  des contrat
	 */
	public static String getTaciteReconductionRenewalBatchQuery(){
		return DM008_Contract.getTaciteReconductionRenewalBatchQuery();
	}

	/**
	* @description A method that return the type of notification
	* @author D&A TECHNOLOGIES 
	* @param sObjectApiName 
	* @return String 
	**/
	public static String getNotifactionAction(String sObjectApiName){
		return DM008_Contract.getNotifactionAction(sObjectApiName);
	}
    
    public static List<ContractLine__c> getListByContract(Set<Id> contractIds) {
        return DM008_Contract.getListByContract(contractIds);
    }
    
    public static void initDecompteDefaultLines(List<Contract__c> contracts){
        String recordTypeDecompteLine = ObjectUtils.recordTypeIdByDevName(EM009_ContractLine.SOBJECT_API_NAME , EM009_ContractLine.DECOMPTE_LINE_RECORD_TYPE_DEV_NAME );
        List<ContractLine__c> clToAdd = new List<ContractLine__c>();
        for(Contract__c contract : contracts){
            ContractLine__c clAvance = new ContractLine__c(
            	Contract__c				= contract.Id,
                Entity__c				= contract.Entity__c,
                HTAmount__c				= 0,
                isAvance__c				= true,
                RecordTypeId			= recordTypeDecompteLine,
                CompleteDescription__c 	= Label.Avance
            );
            ContractLine__c clProjet = new ContractLine__c(
            	Contract__c				= contract.Id,
                Entity__c				= contract.Entity__c,
                HTAmount__c				= 0,
                RecordTypeId			= recordTypeDecompteLine,
                CompleteDescription__c 	= Label.Projet
            );
            clToAdd.add(clAvance);
            clToAdd.add(clProjet);
        }
        ObjectUtils.insertRecord(clToAdd);
	}
	
	    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get total amount of ttc 
    */
    public static Decimal getTotalAmountTTC(Id recordId){
        return DM008_Contract.getTotalAmountTTC(recordId);
	}
	
	//used in testClass
    public static List<Contract__c> getRecordsByFilter(String fields , String filter) {
		return DM008_Contract.getRecordsByFilter(fields,filter);
	}
	    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification 
    * @description get Map contract map by Id
    */
    public static Map<Id , Contract__c> getMapContractById(Set<Id> ids){
		Map<Id , Contract__c> contractMapById = new Map<Id , Contract__c>();	
		List<Contract__c> contrats = DM008_Contract.getListByIds(ids);
		if(contrats != null && contrats.size() > 0){
			for(Contract__c  contrat : contrats){
				contractMapById.put(contrat.Id , contrat);
			}
		}
		return contractMapById;
	}

}