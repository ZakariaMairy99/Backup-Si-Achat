public class CustomLookUpController {
    @AuraEnabled
    public static List < sObject > fetchLookUpValues(String searchKeyWord, String objectName, String fieldAPIName, String filter) {
        system.debug('ObjectName-->' + objectName);
        String searchKey = '%' + searchKeyWord + '%';
        List < sObject > returnList = new List < sObject > ();
        
        if(objectName == EM015_Group.SOBJECT_API_NAME){
            List<User> users = EM010_User.getListByIds(new Set<Id>{UserInfo.getUserId()});
            if(users != null && users.size() > 0){
                //Work around for getting groupes by country
                Map<Id, String> mapGroupes = EM015_Group.getMapBySearchKeyAndUsersCountries(searchKeyWord, new Set<String>{users[0].Country__c});
                returnList = EM015_Group.getListByIds(mapGroupes.keySet());
            }
        }else
        {
            // Create a Dynamic SOQL Query For Fetch Record List with LIMIT 5   
            String sQuery =  'select id, ' + fieldAPIName + ' from ' + objectName + ' where ' + fieldAPIName + ' LIKE: searchKey ';
            if(filter != null && filter != ''){
                sQuery += 'AND ' + filter + ' ';
            }
            sQuery+= 'order by createdDate DESC limit 5';
            List <sObject> lstOfRecords = Database.query(sQuery);
            
            for (sObject obj: lstOfRecords) {
                returnList.add(obj);
            }
        }
        return returnList;
    }
}