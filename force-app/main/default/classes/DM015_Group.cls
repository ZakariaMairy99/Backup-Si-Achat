/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 015 - Gestion de l'objet Group
 */
public with sharing class DM015_Group {
    private static String CLASS_NAME = 'DM015_Group';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Group> getListByIds(Set<Id> grpIds){
        return [SELECT Id,Name FROM Group WHERE Id IN :grpIds];
    }
    
    /**
    * @Description      :   This method returns Map<GroupeId, GroupName> of a specefic countries.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   searchKey => LIKE group Name
    * @Return           :   Map<Id, String> Map of groupes
    **/
    public static Map<Id, String> getMapBySearchKeyAndUsersCountries(String searchKeyWord, Set<String> countries){
        PAD.debugLogBegin(CLASS_NAME, 'getMapBySearchKeyAndUsersCountries', '[searchKeyWord] :' + searchKeyWord + ' [countries] : ' + countries);
        
        Map<Id, String> mapGroupes = new Map<Id, String>();
        String searchKey = '%' + searchKeyWord + '%';
        
        String soqlQuery = 'SELECT groupId grpId, Group.DeveloperName grpName ' +
                        'FROM GroupMember ' +
                        'WHERE Group.DeveloperName LIKE: searchKey AND UserOrGroupId IN (Select Id FROM User where Country__c IN :countries) ' + 
            			'GROUP BY groupId, Group.DeveloperName ' + 
                        'Limit 5';
        
		List<AggregateResult> results = new List<AggregateResult>((List<AggregateResult>)Database.query(soqlQuery));
        for(AggregateResult agResult : results){
            mapGroupes.put( (Id)agResult.get('grpId') , (String)agResult.get('grpName'));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getMapBySearchKeyAndUsersCountries', '[RESULTS] :' + mapGroupes);
        return mapGroupes;
    }
    
    /**
    * @Description      :   This method returns groupe members of groups ids passed in params.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   groupeIds => set of groupes Id(s)
    * @Return           :   List<GroupMember> list of group members
    **/
    public static List<GroupMember> getListGroupMembersByGroupIds(Set<Id> groupeIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListGroupMembersByGroupIds', '[groupeIds] :' + groupeIds);

        List<GroupMember> listGroupMember = new List<GroupMember>();

        if (groupeIds != null && groupeIds.size() > 0) {
            String soqlQuery = 'SELECT Id, UserOrGroupId FROM GroupMember WHERE groupId IN :groupeIds';
            listGroupMember = new List<GroupMember>((List<GroupMember>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListGroupMembersByGroupIds', '[RESULTS] :' + listGroupMember);
        return listGroupMember;
    }
}