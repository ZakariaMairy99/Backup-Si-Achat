@isTest(SeeAllData=true)
public class MapsPatrimoineTest {

      public static TestMethod void testgetAllPatrimoine() {

        list<Patrimoine__c> ListPatrimoineTest = new MapsPatrimoine().getAllPatrimoineList();

    }
    
     public static TestMethod void testgetMapPatrimoine() {

        list<Patrimoine__c> ListPatrimoineTest = new MapsPatrimoine().getMapsPatrimoineList();

    }
    
    public static TestMethod void tesTsetMapCenter() {

        string centrMap = new MapsPatrimoine().setMapCenter('120, avenue Hassan II,Casablanca,MAROC');

    }
    
    public static TestMethod void tesTgetMapCenter() {

        string centrMap = new MapsPatrimoine().getMapCenter();

    }
    
    public static TestMethod void tesTsetCenter() {
        
         MapsPatrimoine mapPage = new MapsPatrimoine() ; 
      	mapPage.setCenter() ; 


    }

 
    
}