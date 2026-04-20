/** 
* @author D&A TECHNOLOGIES
* @date Création 
* @description Entity Manager 001 - Gestion de l'objet Account  
*/
public with sharing class EM001_Account {
    
    //debut
    public final static String RT_StateSupplier = ObjectUtils.recordTypeIdByDevName( 'Account', 'StateSupplier' );//fournisseur d'etat
    public final static String RT_ForeignSupplier = ObjectUtils.recordTypeIdByDevName( 'Account', 'ForeignSupplier' );//Fournisseur étranger
    public final static String RT_InterCompanySupplier = ObjectUtils.recordTypeIdByDevName( 'Account', 'InterCompanySupplier' );//Fournisseur inter société
    public final static String RT_LocalSupplier = ObjectUtils.recordTypeIdByDevName( 'Account', 'LocalSupplier' );//Fournisseur local
    public final static String RT_PassengerSupplier = ObjectUtils.recordTypeIdByDevName( 'Account', 'PassengerSupplier' );//Fournisseur passager
    public final static String RT_TechnicalSupplier = ObjectUtils.recordTypeIdByDevName( 'Account', 'TechnicalSupplier' );//Fournisseur technique
    public final static String COUNTRY_MA ='MA';
    public final static String STATUS_BEING_CREATED = 'En cours de création';
    public final static String STATUS_BEING_VALIDATED = 'En cours de validation';
    public final static String STATUS_VALIDE = 'Validé(e)';
    public final static String STATUS_BLOQUE = 'Bloqué';
    public final static String STATUS_BLACKLISTE = 'Blacklisté';
    public final static String STATUS_REJECTED = 'Rejeté(e)';
    //fin

    public final static String STATUS_IN_PROGRESS = 'in progress';
    public final static String STATUS_APPOUVED = 'Approuved';  
    
    public final static String TYPE_TECHNIQUE = 'technique'; 
    public  final static String SOBJECT_API_NAME  = 'Account';
    
     /**
      * @author D&A TECHNOLOGIES
      * @date Création 16/06/2020
      * @description Method to extract a list of accounts' ID
      * @param listAccount : the list of accounts
      * @return List<Id> list of accounts' Id
      */
     public static List<Id> getListId(List<Account> listAccount){                                            
        List<Id> listId = new List<Id>();
        for (Account acc : listAccount){
        	listId.add(acc.Id);
        }
        return listId;
     }
     
	/**
      * @description Method to get a list of Account by ids
      * @param list of Account Id(s)
      * @return List<Account> list of accounts
      */
	public static List<Account> getListByIds(Set<Id> accountIds){
		return DM001_Account.getListByIds(accountIds);
     }
     
	/**
      * @description Method to get a list of All Account
      * @return List<Account> list of accounts
      */
	public static List<Account> getAll(){
		return DM001_Account.getAll();
	}
     

     /**
      * @description Standard method to update a list of accounts
      * @param accounts List of Accounts to update
      * @return N/A
      */
     public static void updateAccounts(List<Account> accounts){
          DM001_Account.updateAccounts(accounts);
     }

     /**
      * @description method returning SaveResults, to update a list of accounts 
      * @param accounts List of Accounts to update
      * @return List of SaveResults
      */
     public static List<Database.SaveResult> updateWithResults(List<Account> accounts){
          return DM001_Account.updateWithResults(accounts);
     }

     /**
      * @description Standard method to insert a list of accounts
      * @param accounts List of Accounts to insert
      * @return N/A
      */
     public static void insertAccounts(List<Account> accounts){
          DM001_Account.insertAccounts(accounts);
     }

     /**
      * @description method returning SaveResults, to insert a list of accounts 
      * @param accounts List of Accounts to insert
      * @return List of SaveResults
      */
     public static List<Database.SaveResult> insertWithResults(List<Account> accounts){
          return DM001_Account.insertWithResults(accounts);
     }
    
    public static List<Account> getListByNames(List<String> names){
        return DM001_Account.getListByNames(names);
    }

     /**
      * @description Standard method to delete a list of accounts
      * @param accounts List of Accounts to delete
      * @return N/A
      */
     public static void deleteList(List<Account> accounts){
          DM001_Account.deleteList(accounts);
     }
    
     /**
      * @description Méthode permettant de récupérer un maping by name 
      * @param souscriptionsIds set<Id> Liste des ids account 
      * @return Map<String,Account> maping account by name
      */
     public static Map<String,Account> getMapSousIDHsouByIds(Set<Id> accountIds){
        
        Map<String,Account> mapByName = new Map<String,Account>();
        List<Account> listAccount = DM001_Account.getListByIds(accountIds); 

        for(Account acc :listAccount){ 
            mapByName.put(acc.Name,acc);
        }

        return mapByName;
     }

     /**
      *  @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode used in GetSupplierM8Rest
      */
     public static List<Account> getListWithSupplierEntitiesByFilters(String filter) {
          return DM001_Account.getListWithSupplierEntitiesByFilters(filter);
     }

     /**
      *  @author D&A TECHNOLOGIES
      * @date Création 
      * @description methode used to get supplier And all his related Lists
      */
     public static List<Account> getListWithRelatedLists(Set<Id> accIds) {
          return DM001_Account.getListWithRelatedLists(accIds);
     }

}