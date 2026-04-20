public class MapsPatrimoine {
	
    private String mapCenter ='120, avenue Hassan II,Casablanca,MAROC';
    private integer zoom = 15;
    
    
    public list<Patrimoine__c> getAllPatrimoineList() {
        system.Debug('#### >>> Start of  controller VFC01_MapsPatrimoine <<< run by ' + UserInfo.getName());
        
        //init list
        list<Patrimoine__c> ListPatrimoine = new list<Patrimoine__c>();
        
        ListPatrimoine = [SELECT id, Name, Adresse__c, Ville__c, Numero_immeuble__c, Latitude__c, Longitude__c FROM Patrimoine__c Where  Recordtype.Name='Immeuble' AND Latitude__c != null AND Longitude__c != null];
        
        system.Debug('#### >>> ListPatrimoine :' +ListPatrimoine);
        
        return ListPatrimoine;
}
    
    public ApexPages.StandardSetController setCon {
        get {
            if(setCon == null) {
                setCon = new ApexPages.StandardSetController(Database.getQueryLocator(
                      [SELECT id, Name, Adresse__c, Ville__c, Numero_immeuble__c, Latitude__c, Longitude__c FROM Patrimoine__c Where  Recordtype.Name='Immeuble' AND Latitude__c != null AND Longitude__c != null]));
            }
            return setCon;
        }
        set;
    }

    // Initialize setCon and return a list of records
   
    public List<Patrimoine__c> getMapsPatrimoineList() {
         setCon.setpagesize(15);
         return (List<Patrimoine__c>) setCon.getRecords();
    }
    
    public String setMapCenter(String center) {
    return this.mapCenter = center;
    }
    
    public String getMapCenter() {
        return this.mapCenter;
    }
    
    public PageReference setCenter() {
        return null;
    }
        
}