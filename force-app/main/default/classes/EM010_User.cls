/**
* @File Name        :  EM010_User
* @Description      :  Entity Manager 010 : Gestion de l'objet User.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class EM010_User {

    //aniss
    public final static String PAYS_MAROC = 'MA';
    
    private static String CLASS_NAME = 'EM010_User';
    
    /**
    * @Description      :   This method returns Map<Id, SObject> of users by ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   userIds => list of user Id(s)
    * @Return           :   map of users by ids
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
    public static Map<Id, User> getMapByIds(Set<Id> userIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getMapByIds', '[userIds] :' + userIds);

        Map<Id, User> mapUserList = new Map<Id, User>(DM010_User.getListByIds(userIds));
        
        PAD.debugLogEnd(CLASS_NAME, 'getMapByIds', '[RESULTS] :' + mapUserList);
        return mapUserList;
    }
    
    public static List<User> getListByIds(Set<Id> userIds) {

        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[userIds] :' + userIds);

        List<User> listUsers = DM010_User.getListByIds(userIds);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + listUsers);

        return listUsers;
    } 

    /**
    * @Description      :   This method returns Map<Id, SObject> of users in a group.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   groupId => group Id
    * @Return           :   map of users in a group
    * @Modification Log :
 
    * -------------------------------------------------------------------------------------
    **/
    public static List<User> getListByGroupId(Id groupId) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByGroupId', '[groupId] :' + groupId);

        List<User> userList = DM010_User.getListByGroupId(groupId);

        PAD.debugLogEnd(CLASS_NAME, 'getListByGroupId', '[RESULTS] :' + userList);
        return userList;
    }
     

}