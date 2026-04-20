/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification 
* @description Datas Manager 001 - Gestion des requêtes sur l'objet Account
*/
public with sharing class DM001_Account {
    // Class' name 
    private static String CLASS_NAME = 'DM001_Account';

    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('Account');



    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 
     * @description Method to get a list of Account by ids
     * @param list of Account Id(s)
     * @return List<Account> list of accounts
     */
    public static List<Account> getListByIds(Set<Id> accountIds) {

        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[accountIds] :' + accountIds);

        List<Account> accList = new List<Account>();

        if (accountIds != null && accountIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ',RecordType.DeveloperName FROM Account WHERE Id IN :accountIds';
            accList = new List<Account>((List<Account>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + accList);

        return accList;
    }


    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 
     * @description Method to get a list of All Account
     * @return List<Account> list of accounts
     */
    public static List<Account> getAll() {

        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');

        List<Account> accList = new List<Account>();

        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM Account ORDER BY Name ';
        accList = new List<Account>((List<Account>)Database.query(soqlQuery));

        PAD.debugLogEnd(CLASS_NAME, 'getAll', '[RESULTS] :' + accList);

        return accList;
    }
    
    public static List<Account> getListByNames(List<String> names){
        PAD.debugLogBegin(CLASS_NAME, 'getAll', '');

        List<Account> accList = new List<Account>();
        String fields = ALL_FIELDS;
        String soqlQuery = 'SELECT ' + fields + ' FROM Account where Name IN :names ';
        accList = new List<Account>((List<Account>)Database.query(soqlQuery));
        PAD.debugLogEnd(CLASS_NAME, 'getAll', '[RESULTS] :' + accList);
        
        return accList;
    }
    
    /**
     * @description Standard method to update a list of accounts
     * @param accounts List of Accounts to update
     * @return N/A
     */
    public static void updateAccounts(List<Account> accounts) {

        PAD.debugLogBegin(CLASS_NAME, 'updateAccounts', '[Accounts] :' + accounts);

        if (accounts != null && accounts.size() > 0) {
            ObjectUtils.updateByPassingValidation(accounts);
        }

        PAD.debugLogEnd(CLASS_NAME, 'updateAccounts', '[RESULTS] :' + accounts);
    }

    /**
     * @description method returning SaveResults, to update a list of accounts
     * @param accounts List of Accounts to update
     * @return List of SaveResults
     */
    public static List<Database.SaveResult> updateWithResults(List<Account> accounts) {
        String methodName = 'updateWithResults';

        PAD.debugLogBegin(CLASS_NAME, methodName, '[Accounts] :' + accounts);

        List<Database.SaveResult> lsr = new List<Database.SaveResult>();
        if (accounts != null && accounts.size() > 0) {
            lsr = ObjectUtils.updateByPassingValidationWithSaveResult(accounts, false);
        }

        PAD.debugLogEnd(CLASS_NAME, methodName, '[RESULTS] :' + lsr);
        return lsr;
    }

    /**
     * @description Standard method to insert a list of accounts
     * @param accounts List of Accounts to insert
     * @return N/A
     */
    public static void insertAccounts(List<Account> accounts) {

        PAD.debugLogBegin(CLASS_NAME, 'insertAccounts', '[Accounts] :' + accounts);

        if (accounts != null && accounts.size() > 0) {
            insert accounts;
        }

        PAD.debugLogEnd(CLASS_NAME, 'insertAccounts', '[RESULTS] :' + accounts);
    }

    /**
     * @description method returning SaveResults, to insert a list of accounts
     * @param accounts List of Accounts to insert
     * @return List of SaveResults
     */
    public static List<Database.SaveResult> insertWithResults(List<Account> accounts) {

        PAD.debugLogBegin(CLASS_NAME, 'insertWithResults', '[Accounts] :' + accounts);

        List<Database.SaveResult> lsr = new List<Database.SaveResult>();
        if (accounts != null && accounts.size() > 0) {
            lsr =  Database.insert(accounts, false);
        }

        PAD.debugLogEnd(CLASS_NAME, 'insertWithResults', '[RESULTS] :' + lsr);
        return lsr;
    }

    /**
     * @description Standard method to delete a list of accounts
     * @param accounts List of Accounts to delete
     * @return N/A
     */
    public static void deleteList(List<Account> accounts) {
        String methodName = 'deleteList';

        PAD.debugLogBegin(CLASS_NAME, methodName, '[Accounts] :' + accounts);

        if (accounts != null && accounts.size() > 0) {
            delete accounts;
        }

        PAD.debugLogEnd(CLASS_NAME, methodName, '[RESULTS] :' + accounts);
    }


    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 
     * @description
     */
    public static List<Account> getListWithSupplierEntitiesByFilters(String filter) {

        PAD.debugLogBegin(CLASS_NAME, 'getListWithSupplierEntitiesByFilters', '[Filters] : '+filter);
        List<Account> accList = new List<Account>();
        if( filter != null && filter != '' ){
            String supplierEntitie_AllFields = DM000_sObjectDescriber.constructFieldListForQueryFrom('SupplierEntity__c');
            String soqlQuery = 'SELECT ' + ALL_FIELDS + ',Parent.Name,RecordType.Name,(SELECT ' + supplierEntitie_AllFields + ',Entity__r.EntityCode__c FROM SupplierEntities__r)'+
                              ' FROM Account WHERE ' + filter;
            accList = new List<Account>((List<Account>)Database.query(soqlQuery));
        }
        PAD.debugLogEnd(CLASS_NAME, 'getListWithSupplierEntitiesByFilters', '[RESULTS] :' + accList);
        return accList;
    }

    /**
     *  @author D&A TECHNOLOGIES
     * @date Création 
     * @description methode used to get supplier And all his related Lists
     */
    public static List<Account> getListWithRelatedLists(Set<Id> accIds) {
        return [SELECT Id ,
                      (SELECT Id FROM Contrats__r), 
                      (SELECT Id FROM PurchaseOrders__r), 
                      (SELECT Id FROM Invoices__r), 
                      (SELECT Id FROM TechnicalPayments__r) 
                FROM Account 
                WHERE Id IN :accIds];
    }
}