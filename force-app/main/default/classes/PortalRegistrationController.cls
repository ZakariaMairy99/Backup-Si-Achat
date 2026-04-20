public without sharing class PortalRegistrationController {

    public class SupplierDTO {
        @AuraEnabled public String raisonSociale {get;set;}
        @AuraEnabled public String nomCommercial {get;set;}
        @AuraEnabled public String formeJuridique {get;set;}
        @AuraEnabled public String country {get;set;}
        @AuraEnabled public String countryLabel {get;set;}
        @AuraEnabled public String ice {get;set;}
        @AuraEnabled public String rc {get;set;}
        @AuraEnabled public String identifiantFiscal {get;set;}
        @AuraEnabled public String siret {get;set;}
        @AuraEnabled public String tva {get;set;}
        @AuraEnabled public String identifiantFiscal1 {get;set;}
        @AuraEnabled public String identifiantFiscal2 {get;set;}
        
        @AuraEnabled public String address {get;set;}
        @AuraEnabled public String postalCode {get;set;}
        @AuraEnabled public String city {get;set;}
        @AuraEnabled public String phone {get;set;}
        @AuraEnabled public String website {get;set;}
        @AuraEnabled public String emailEntreprise {get;set;}
        
        @AuraEnabled public String dateCreation {get;set;}
        @AuraEnabled public String typeEntreprise {get;set;}
        @AuraEnabled public String categorieFournisseur {get;set;}
        @AuraEnabled public String effectifTotal {get;set;}
        @AuraEnabled public String effectifEncadrement {get;set;}
        @AuraEnabled public String certifications {get;set;}
        @AuraEnabled public Boolean hsePolicy {get;set;}
        @AuraEnabled public String exercicesClos {get;set;}
        
        @AuraEnabled public String civility {get;set;}
        @AuraEnabled public String contactNom {get;set;}
        @AuraEnabled public String contactPrenom {get;set;}
        @AuraEnabled public String contactMobile {get;set;}
        @AuraEnabled public String otherPhone {get;set;}
        @AuraEnabled public String contactEmail {get;set;}
        @AuraEnabled public String language {get;set;}
        @AuraEnabled public String timezone {get;set;}
        @AuraEnabled public String id {get;set;}

        // ARF Fields
        @AuraEnabled public String arfNumeroAttestation {get;set;}
        @AuraEnabled public String arfDateEdition {get;set;}
        @AuraEnabled public String arfEstEnRegularite {get;set;}
        @AuraEnabled public String arfGaranties {get;set;}
        @AuraEnabled public String arfPasEnRegle {get;set;}
        
        @AuraEnabled public String arfIdentifiantFiscal {get;set;}
        @AuraEnabled public String arfIce {get;set;}
        @AuraEnabled public String arfRc {get;set;}
        @AuraEnabled public String arfTaxePro {get;set;}
        @AuraEnabled public String arfDateReception {get;set;}
    }

    public class FileDTO {
        @AuraEnabled public String fileName {get;set;}
        @AuraEnabled public String base64Data {get;set;}
        @AuraEnabled public String contentType {get;set;}
    }

    @AuraEnabled
    public static String submitRegistration(String jsonData, List<FileDTO> files) {
        try {
            System.debug('Données reçues : ' + jsonData);
            SupplierDTO dto = (SupplierDTO) JSON.deserialize(jsonData, SupplierDTO.class);

            Account newAccount = new Account();
            if (String.isNotBlank(dto.id)) {
                newAccount.Id = dto.id;
            }
            newAccount.Name = dto.raisonSociale;
            newAccount.BillingStreet = dto.address;
            newAccount.BillingCity = dto.city;
            newAccount.BillingPostalCode = dto.postalCode;
            newAccount.BillingCountryCode = dto.country; // Use Code for ISO
            newAccount.Phone = dto.phone;
            newAccount.Website = dto.website;
            newAccount.DBA__c = dto.nomCommercial;
            newAccount.LegalForm__c = dto.formeJuridique;
            // Custom Mapping for Country__c Restricted Picklist
            // User provided API values: Maroc -> MA, France -> France, others -> French Name
            if (dto.country != null && (dto.country.equalsIgnoreCase('MA') || dto.country.equalsIgnoreCase('Maroc'))) {
                newAccount.Country__c = 'MA';
            } else if (dto.country != null && (dto.country.equalsIgnoreCase('FR') || dto.country.equalsIgnoreCase('France'))) {
                newAccount.Country__c = 'France';
            } else if (String.isNotBlank(dto.countryLabel)) {
                 // For all other countries, use the Label passed from JS (which should match the API name)
                newAccount.Country__c = dto.countryLabel;
            } else {
                // Fallback
                newAccount.Country__c = dto.country;
            }
            
            if (String.isNotBlank(dto.ice)) {
                String cleanedIce = dto.ice.replaceAll('\\s+', '');
                if (cleanedIce.isNumeric()) {
                    newAccount.CommonCompanyIdentifier__c = Decimal.valueOf(cleanedIce);
                }
            }
            
            newAccount.RC__c = dto.rc;
            newAccount.FiscalIdentifier__c = dto.identifiantFiscal;
            newAccount.Siret__c = dto.siret;
            newAccount.VATNumber__c = dto.tva;
            newAccount.Identifiant_fiscal_1__c = dto.identifiantFiscal1;
            newAccount.Identifiant_fiscal_2__c = dto.identifiantFiscal2;
            newAccount.EmailPrincipale__c = dto.emailEntreprise;
            
            try {
                if (String.isNotBlank(dto.dateCreation)) {
                    newAccount.DateCreation__c = Date.valueOf(dto.dateCreation);
                }
            } catch(Exception e) {
                System.debug('Error parsing Date: ' + e.getMessage());
            }
            
            newAccount.SupplierType__c = dto.typeEntreprise;
            newAccount.Categorie_fournisseur__c = dto.categorieFournisseur;
            
            // Map the metrics and certifications to existing fields
            newAccount.Nombre_d_employes__c = dto.effectifTotal;
            newAccount.Effectif_Encadrement__c = dto.effectifEncadrement;
            newAccount.Certifications_generales__c = dto.certifications;
            newAccount.PolitiqueHSE__c = dto.hsePolicy;
            newAccount.ExercicesClos__c = dto.exercicesClos;

            // Record Type Logic
            Id localRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('LocalSupplier').getRecordTypeId();
            Id foreignRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('ForeignSupplier').getRecordTypeId();
            
            if (String.isNotBlank(dto.country) && (dto.country.equalsIgnoreCase('MA') || dto.country.equalsIgnoreCase('Maroc'))) {
                newAccount.RecordTypeId = localRecordTypeId;
            } else {
                newAccount.RecordTypeId = foreignRecordTypeId;
            }

            // DML in without sharing context to bypass Guest Profile restrictions
            System.debug('Inserting/Updating Account: ' + newAccount);
            if (newAccount.Id != null) {
                update newAccount;
            } else {
                insert newAccount;
            }
            
            Id createdAccountId = newAccount.Id;
            System.debug('Account ID: ' + createdAccountId);

            // Contact Creation
            Contact newContact = new Contact();
            // Check if contact already exists for this account
            List<Contact> existingContacts = [SELECT Id FROM Contact WHERE AccountId = :createdAccountId LIMIT 1];
            if (!existingContacts.isEmpty()) {
                newContact.Id = existingContacts[0].Id;
            } else {
                newContact.AccountId = createdAccountId;
            }
            
            newContact.FirstName = dto.contactPrenom;
            newContact.LastName = dto.contactNom;
            newContact.Email = dto.contactEmail;
            newContact.Phone = dto.contactMobile;
            newContact.Salutation = dto.civility;
            newContact.OtherPhone = dto.otherPhone;
            newContact.PreferredLanguage__c = dto.language;
            newContact.Timezone__c = dto.timezone;

            System.debug('Upserting Contact: ' + newContact);
            if (newContact.Id != null) {
                update newContact;
            } else {
                insert newContact;
            }
            
            // Link Account to Primary Contact (User Request)
            // Explicitly linking the created Contact to the Account's Contact field
            Account accToUpdate = new Account(Id = createdAccountId);
            accToUpdate.Contact__c = newContact.Id; 
            
            try {
                update accToUpdate;
                System.debug('Successfully linked Contact ' + newContact.Id + ' to Account ' + createdAccountId);
            } catch(Exception e) {
                System.debug('Could not link contact to account: ' + e.getMessage());
            }

            // Create AttestationDeregularite__c record - Minimal creation for back-office scan
            AttestationDeregularite__c arf = new AttestationDeregularite__c();
            arf.Fournisseur__c = createdAccountId;
            
            insert arf;
            Id arfId = arf.Id;


            // Handle Files
            if (files != null && !files.isEmpty()) {
                List<ContentVersion> cvList = new List<ContentVersion>();
                Id networkId = Network.getNetworkId();
                
                for (FileDTO f : files) {
                    if (String.isNotBlank(f.base64Data)) {
                        ContentVersion cv = new ContentVersion();
                        cv.Title = f.fileName.contains('.') ? f.fileName.substringBeforeLast('.') : f.fileName;
                        cv.PathOnClient = f.fileName;
                        cv.VersionData = EncodingUtil.base64Decode(f.base64Data);
                        
                        // Check if file is ARF
                        // Using FirstPublishLocationId will create the link immediately on insert
                        if (f.fileName != null && f.fileName.startsWithIgnoreCase('Attestation régularité fiscale')) {
                            cv.FirstPublishLocationId = arfId;
                        } else {
                            cv.FirstPublishLocationId = createdAccountId;
                        }

                        if (networkId != null) {
                             cv.NetworkId = networkId;
                        }
                        cvList.add(cv);
                    }
                }
                
                if (!cvList.isEmpty()) {
                    insert cvList;
                    
                    // Logic to ensure Visibility is set to AllUsers and link to Account exists for ARF files too
                    Set<Id> cvIds = new Set<Id>();
                    for(ContentVersion cv : cvList) cvIds.add(cv.Id);
                    
                    List<ContentVersion> insertedCVs = [SELECT ContentDocumentId, FirstPublishLocationId FROM ContentVersion WHERE Id IN :cvIds];
                    List<ContentDocumentLink> cdlList = new List<ContentDocumentLink>();
                    
                    for(ContentVersion cv : insertedCVs) {
                       
                        if (cv.FirstPublishLocationId != createdAccountId) {
                            ContentDocumentLink cdlAcc = new ContentDocumentLink();
                            cdlAcc.ContentDocumentId = cv.ContentDocumentId;
                            cdlAcc.LinkedEntityId = createdAccountId;
                            cdlAcc.ShareType = 'V';
                            cdlAcc.Visibility = 'AllUsers';
                            cdlList.add(cdlAcc);
                        }
                        
                        
                    }
                    
                    if(!cdlList.isEmpty()) {
                        try {
                            upsert cdlList;
                        } catch(Exception e) {
                            System.debug('Error creating additional links: ' + e.getMessage());
                        }
                    }
                }
            }

            return createdAccountId;

        } catch (Exception e) {
            System.debug('Error in submitRegistration: ' + e.getMessage());
            System.debug('Stack Trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Erreur : ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static String processARFDocument(String base64Data, String contentType) {
        try {
            // 1. Validation & Sécurité
            String apiKey = System.Label.Gemini_API_Key;
            
            if (String.isBlank(apiKey)) {
                throw new AuraHandledException('Erreur Config : La clé API Gemini est manquante.');
            }
            if (String.isBlank(base64Data)) {
                throw new AuraHandledException('Erreur : Le fichier est vide.');
            }
            // Sécurité : On s'assure qu'un type MIME est toujours présent
            if (String.isBlank(contentType)) {
                contentType = 'application/pdf';
            }

            // 2. Endpoint (Gemini 2.5 Flash)
            String endpoint = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' + apiKey;

            // 3. Construction du Body JSON
            JSONGenerator gen = JSON.createGenerator(true);
            gen.writeStartObject();
            gen.writeFieldName('contents');
            gen.writeStartArray();
            gen.writeStartObject();
            gen.writeStringField('role', 'user');
            gen.writeFieldName('parts');
            gen.writeStartArray();
            
            // Partie Texte (Prompt)
            gen.writeStartObject();
            gen.writeStringField('text', 'Tu es un expert OCR. Analyse ce document (Attestation de Régularité Fiscale Maroc). Extrais les données et retourne UNIQUEMENT un JSON valide avec ces clés précises : NumeroDidentificationFiscale__c (String), IdentifiantCommunEntreprise__c (String : ICE), NumeroRegistreCommerce__c (String : RC), NumeroDidentificationTaxePro__c (String : Taxe Pro), DateEdition__c (String : Format YYYY-MM-DD), DateReceptionDemande__c (String : Format YYYY-MM-DD), NumeroAttestation__c (String), EstEnRegularite__c (Boolean : true si la case "Est en règle" est cochée), AConstiteDesGarantiesSuffisante__c (Boolean), NestPasEnRegle__c (Boolean). Si une valeur est absente, mets null.');
            gen.writeEndObject();
            
            // Partie Image (Base64)
            gen.writeStartObject();
            gen.writeFieldName('inline_data');
            gen.writeStartObject();
            gen.writeStringField('mime_type', contentType);
            gen.writeStringField('data', base64Data);
            gen.writeEndObject();
            gen.writeEndObject();

            gen.writeEndArray();
            gen.writeEndObject();
            gen.writeEndArray();
            gen.writeEndObject();
            
            String requestBody = gen.getAsString();
            
            // 4. Envoi de la requête HTTP
            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setBody(requestBody);
            req.setTimeout(60000); // 60 secondes timeout
            
            Http http = new Http();
            HttpResponse res = http.send(req);
            
            if (res.getStatusCode() == 200) {
                // 5. Parsing de la réponse
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                List<Object> candidates = (List<Object>) responseMap.get('candidates');
                if (candidates != null && !candidates.isEmpty()) {
                    Map<String, Object> firstCandidate = (Map<String, Object>) candidates[0];
                    Map<String, Object> content = (Map<String, Object>) firstCandidate.get('content');
                    List<Object> parts = (List<Object>) content.get('parts');
                    if (parts != null && !parts.isEmpty()) {
                        Map<String, Object> firstPart = (Map<String, Object>) parts[0];
                        String text = (String) firstPart.get('text');
                        
                        // Nettoyage du Markdown (```json ... ```)
                        if (String.isNotBlank(text)) {
                            text = text.replaceAll('```json', '').replaceAll('```', '').trim();
                            return text;
                        }
                    }
                }
                return '{}';
            } else {
                // Retourne l'erreur brute pour débogage (ex: modèle inexistant)
                throw new CalloutException('Erreur Gemini API (' + res.getStatusCode() + '): ' + res.getBody());
            }

        } catch (Exception e) {
            System.debug('Erreur dans processARFDocument: ' + e.getMessage());
            throw new AuraHandledException('Erreur technique : ' + e.getMessage());
        }
    }
}