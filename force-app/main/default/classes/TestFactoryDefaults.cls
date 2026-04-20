/**
 * @File Name: TestFactoryDefaults.cls
 * @Description: Default methode can be used in unit tests to create test data.
 * @Author: D&A TECHNOLOGIES
 * @Source : https://github.com/dhoechst/Salesforce-Test-Factory
 * @Group: Apex Class
 *
 * ---------------------------------------------------------------------------------------- *
 * Ver       Date     
 * 1.0     2020-07-15
 **/

@IsTest
public class TestFactoryDefaults {
    
    /******************************* RULES TO RESPECT ***********************************/
    // To specify defaults for objects, use the naming convention [ObjectName]Defaults.
    // For custom objects, omit the __c from the Object Name

    /******************************** Standard Objects **********************************/

    //toReview: (bcp de type de fournisseur)
    public class AccountDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                Account.Name => 'Local Supplier Test',
                //Account.RecordTypeId => EM001_Account.RT_LocalSupplier,
                Account.Status__c => EM001_Account.STATUS_VALIDE,
                Account.Country__c => 'MA',
                Account.AccountNumber__c => '142100007304',
                Account.BillingPostalCode => '20000',
                Account.BillingCity => 'Casablanca',
                Account.BillingStreet => 'Rue Hassane 2',
                Account.MethodOfPayment__c => EM012_Invoice.VIRMENT_PAYMENTMETHOD,
                Account.BankKey__c => '4000' ,
                Account.PaymentTerms__c => 'Z010'

                //Account.SupplierType__c => 'Clinique'
             };
        }
    }

    public class ContactDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                Contact.FirstName => 'First',
                Contact.LastName => 'Last'
            };
        }
    }

    public class OpportunityDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                Opportunity.Name => 'Test Opportunity',
                Opportunity.StageName => 'Closed Won',
                Opportunity.CloseDate => System.today()
            };
        }
    }

    public class CaseDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                Case.Subject => 'Test Case'
            };
        }
    }
    
    //PermissionSetAssignment
    public class PermissionSetAssignmenttDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                
            };
        }
    }
    
    /********************************** Custom Objects ***********************************/

    //Fournisseur local (LocalSupplier)
    public class LocalSupplierDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                Account.Name => 'Local Supplier Test',
                Account.RecordTypeId => EM001_Account.RT_LocalSupplier,
                Account.Status__c => EM001_Account.STATUS_BEING_CREATED,
                Account.Country__c => 'MA'
            };
        }
    }
	
	
    
    public class ProductDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                //Product__c.Name => 'Test Product',
                //Product__c.ProductType__c => 'Charge',//toDo : get dynamically from EM_Product...
                //Product__c.Price__c => 10.00
            };
        }
    }
    
    public class OrgWideEmailAddress implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }

    public class PurchaseOrderDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                PurchaseOrder__c.ReceptionBy__c => 'Quantité'
            };
        }
    }

    public class PurchasingLineDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               PurchasingLine__c.Quantity__c => 100
            };
        }
    }

    public class CatalogDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               Catalog__c.Title__c => 'atestCatalog'
            };
        }
    }

    //PurchaseFamilyCode
    public class PurchaseFamilyCodeDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }

    //OrderForm
    public class OrderFormDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }

    //Reception
    public class ReceptionDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
    
    //ReceptionLine
    public class ReceptionLineDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
    
    //Entity
    public class EntityeDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
             Entity__c.EntityCode__c => 'MA01' ,
             Entity__c.Pays__c => 'MA'    
            };
        }
    }
    //Group 
        public class GroupDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
        //Groupmember 
        public class GroupMemberDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
    
    //Code TVA
    public class VATCodeDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               VATCode__c.Name => 'V2 - (TVA NON DEDUCTIBLE CHARGES 10%)', 
              // VATCode__c.VATCode__c.VAT__c => 10,
               VATCode__c.VAT__c => 10,
               VATCode__c.VATCodeNumber__c => 'V2'    
            };
        }
    }
    
    
    //Adress
    public class AddressDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               Address__c.Name => 'Name Address'
            };
        }
    }
    
    //Frequency
    public class FrequencyDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
              
            };
        }
    }
    
    //Contrat
    public class ContratDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
					Contract__c.ContractStartDate__c => System.today(),
                    Contract__c.ExpirationDate__c =>  System.today().addYears(1),
                    Contract__c.MinimumContratcAmountHT__c => 100 ,
				//	Contract__c.TotalAmountOfContract__c => 1000 ,
                    Contract__c.NotifyAmountEquOrInfToPerc__c => 10,
                    Contract__c.NbrNotifPerDayBeforeContractExp__c => 2,
                    Contract__c.SendReminderEveryNbrDays__c => 3,
                   // Contract__c.TotalAmountHT__c => 2000,
                    Contract__c.Frequency__c => 'Mois',
                    Contract__c.BillingDate__c => System.today().addDays(25),
                    Contract__c.Status__c => 'En cours de création',
                    Contract__c.TacitlyRenewed__c => true
            };
        }
    }
    
    //ContractLine
    public class ContractLineDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
              	ContractLine__c.HTAmount__c => 1000,
				ContractLine__c.MilestoneDate__c => date.newinstance(2020,12,12)
            };
        }
    }

    
    //Invoice
    public class InvoiceDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                Invoice__c.PostingDate__c => System.today(),
                Invoice__c.InvoiceDate__c => System.today(),
                Invoice__c.PaymentMethod__c => EM012_Invoice.PAIEMENT_METHODE_CHECK,
                Invoice__c.PaymentCondition__c => EM012_Invoice.IMMEDIAT_PAYMENTCONDITION 
            };
        }
    }
    
    //InvoiceLine
    public class InvoiceLineDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               InvoiceLine__c.UnitPriceHT__c  => 100,
               InvoiceLine__c.Quantity__c  => 50,
               InvoiceLine__c.VATAmount__c => 10
            };
        }
    }
    

    
    //Absence
    public class AbsenceDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               	Absence__c.StartDate__c   => System.today(),
               	Absence__c.EndDate__c   => System.today() + 9
            };
        }
    }

    //User 
        public class UserDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                User.Username => randomizeString('TestUserNotif') +'@test.com',
                User.LastName => 'test',
                User.FirstName => 'TEST1',
                User.Email => 'testClass@gmail.com',
                User.Alias => 'tt',
                User.LanguageLocaleKey => 'en_US',
                User.TimeZoneSidKey => 'America/Los_Angeles',
                User.LocaleSidKey => 'en_US',
                User.EmailEncodingKey => 'UTF-8',
                User.Country__c => 'MA' 
            };
        }
    }
    //ApprovalMatrixParameter
    public class ApprovalMatrixParameterDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
    
    //Centre de cout
    public class CostCenterDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
    
    //TaskDefaults
	public class TaskDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
    
    //BudgetDefaults
    public class BudgetDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               
            };
        }
    }
        
    
    //ContentVersionDefaults
    public class ContentVersionDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
               ContentVersion.Title => 'Test file'  
            };
        }
    }
     //ContentDocumentLinkDefaults
    public class ContentDocumentLinkDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
              ContentDocumentLink.shareType => 'V' 	
            };
        }
    }

    //  AssetCode
    public class AssetCodeDefaults implements TestFactory.FieldDefaults {
        public Map<Schema.SObjectField, Object> getFieldDefaults() {
            return new Map<Schema.SObjectField, Object>{
                AssetCode__c.Name=> 'TestCodeImmo',
                AssetCode__c.Quantity__c=> 12
                
                    
               
            };
        }
    }
    
    //
    
    /**---------------------------------------------------------------------------------------- 
    * @Description: Create test users
    * @Author: KARTIT ISMAIL
    * Date: 17/7/2020
    ---------------------------------------------------------------------------------------- */
    //la méthode retourne une chaîne unique aléatoire
    public static String randomizeString(String name){
        String charsForRandom = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyz';
        String randStr = '';
        while (randStr.length() < 6) {
           Integer idx = Math.mod(Math.abs(Crypto.getRandomInteger()), charsForRandom.length());
           randStr += charsForRandom.substring(idx, idx+1);
        }
        return name+randStr;
    }
    
     //réccupérer l’Id du profile de l’Administrateur système
    public static Id getProfileAdminId(){
        return ([SELECT Id FROM Profile 
                 WHERE name LIKE '%admin%' 
                 ORDER BY CreatedDate ASC LIMIT 1].Id);
    }
    
    //créer un utilisateur admin
    public static User createAdminUser(String name, Id profId){
        return new User(
            Username = randomizeString(Name) +'@test.com',
            LastName = 'admin',
            FirstName = 'user',
            Email = 'adminuser@gmail.com',
            Alias = 'Auser',
            LanguageLocaleKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
        	ProfileId = profId,
            Country__c='MA'
        );
    }

    public static User createUserUsingProfileName(String name, String profName){
        return new User(
            Username = randomizeString(Name) +'@test.com',
            LastName = 'user',
            FirstName = 'test',
            Email = 'userTest@gmail.com',
            Alias = 'uTest',
            LanguageLocaleKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
        	ProfileId = getProfileByName(profName),
            Country__c='MA'
        );
    }

    //réccupérer le profile par le nom
    public static id getProfileByName(String profileName){
        return ([Select Id From Profile
                Where name = :profileName].Id);
    }
    /**---------------------------------------------------------------------------------------*/

}