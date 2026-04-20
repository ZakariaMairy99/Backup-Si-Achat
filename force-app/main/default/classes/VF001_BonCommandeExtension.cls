/**
* @File Name        :  VF001_BonCommandeExtension
* @Description      :  This class is an extension for VF001_BonCommande visual force page.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :
* 1.0       			  					D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/	
public class VF001_BonCommandeExtension {
	private final OrderForm__c orderForm;
    
    public  VF001_BonCommandeExtension(ApexPages.StandardController stdController) {
        this.orderForm = (OrderForm__c)stdController.getRecord();
    }
    
    public List<PurchasingLine__c> getPurshasingLines() {
        return EM004_PurchasingLine.getListByBCIds(new Set<Id>{orderForm.Id});
    }
}