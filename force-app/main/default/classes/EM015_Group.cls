/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entity Manager 015 - Gestion de l'objet Group
 */
public with sharing class EM015_Group {
    
    public  final static String SOBJECT_API_NAME  = 'Group';
    private static String CLASS_NAME = 'EM015_Group';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static List<Group> getListByIds(Set<Id> grpIds){
      return DM015_Group.getListByIds(grpIds);
    }
    
    /**
    * @Description      :   This method returns groupe members of groups ids passed in params.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   groupeIds => set of groupes Id(s)
    * @Return           :   List<GroupMember> list of group members
    **/
    public static List<GroupMember> getListGroupMembersByGroupIds(Set<Id> groupeIds){
		return DM015_Group.getListGroupMembersByGroupIds(groupeIds);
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
        
        Map<Id, String> mapGroupes = DM015_Group.getMapBySearchKeyAndUsersCountries(searchKeyWord, countries);

        PAD.debugLogEnd(CLASS_NAME, 'getMapBySearchKeyAndUsersCountries', '[RESULTS] :' + mapGroupes);
        return mapGroupes;
    }
    
}