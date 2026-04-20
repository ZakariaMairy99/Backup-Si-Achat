public class PDFGeneratorService {
   /* 
    // 1. Cette méthode reçoit l'ordre du Flow
    @InvocableMethod(label='Générer PDF BLI' description='Génère le fichier PDF et l\'attache au Bon de Livraison')
    public static void generateBLIPDF(List<Id> bliIds) {
        // On ne fait PAS le travail ici. On passe le relais à la méthode "Future".
        // Cela permet de séparer la transaction et d'éviter l'erreur "NoDataFound".
        generatePDFAsync(bliIds);
    }
    
    // 2. Cette méthode fait le travail en arrière-plan (Asynchrone)
    @future(callout=true)
    public static void generatePDFAsync(List<Id> bliIds) {
        
        List<ContentVersion> filesToInsert = new List<ContentVersion>();
        
        for(Id bliId : bliIds) {
            
            // On prépare la page
            PageReference pdfPage = Page.Page_BLI_PDF;
            pdfPage.getParameters().put('id', bliId);
            
            Blob pdfBlob;
            
            // Gestion de l'erreur dans les tests unitaires
            if(Test.isRunningTest()) { 
                pdfBlob = Blob.valueOf('Unit Test PDF');
            } else {
                try {
                    // C'est ici que l'erreur se produisait. 
                    // Grâce au @future, l'enregistrement est désormais visible.
                    pdfBlob = pdfPage.getContentAsPDF();
                } catch (Exception e) {
                    // Si ça échoue encore, on évite de faire planter tout le système
                    System.debug('Erreur génération PDF: ' + e.getMessage());
                    continue; 
                }
            }
            
            // Création du fichier
            ContentVersion cv = new ContentVersion();
            cv.Title = 'BLI_' + System.now().format('ddMMyyyy_HHmm') + '.pdf';
            cv.PathOnClient = 'BLI.pdf';
            cv.VersionData = pdfBlob;
            cv.Origin = 'H';
            cv.FirstPublishLocationId = bliId; 
            
            filesToInsert.add(cv);
        }
        
        // Sauvegarde
        if(!filesToInsert.isEmpty()) {
            insert filesToInsert;
        }
    }*/
    // 1. Define the INPUT variables (What comes FROM the Flow)
    public class PDFRequest {
        @InvocableVariable(label='Record ID' description='The ID of the BLI record')
        public Id recordId;

        @InvocableVariable(label='File Name' description='Optional: Name of the file (e.g., MyFile.pdf). Leave blank for default.')
        public String customFileName;
    }

    // 2. Define the OUTPUT variables (What goes back TO the Flow)
    public class PDFResult {
        @InvocableVariable(label='Content Document ID' description='The ID used for File Preview')
        public Id contentDocumentId;

        @InvocableVariable(label='Success' description='True if generated successfully')
        public Boolean isSuccess;

        @InvocableVariable(label='Error Message' description='Contains error details if failed')
        public String errorMessage;
    }

    // 3. The Main Method
    @InvocableMethod(label='Generate PDF & Return ID' description='Generates a PDF synchronously and returns the File ID' category='Files')
    public static List<PDFResult> generateBLIPDF(List<PDFRequest> requests) {
        
        List<PDFResult> results = new List<PDFResult>();
        List<ContentVersion> filesToInsert = new List<ContentVersion>();
        
        // Map to keep track of which file belongs to which result index
        // This ensures the Output List matches the Input List order perfectly
        Map<Integer, ContentVersion> indexToCvMap = new Map<Integer, ContentVersion>();

        for (Integer i = 0; i < requests.size(); i++) {
            PDFRequest req = requests[i];
            PDFResult res = new PDFResult();
            
            // Default failure state
            res.isSuccess = false; 

            // Prepare Page
            PageReference pdfPage = Page.Page_BLI_PDF;
            pdfPage.getParameters().put('id', req.recordId);
            
            Blob pdfBlob;
            
            try {
                if (Test.isRunningTest()) { 
                    pdfBlob = Blob.valueOf('Unit Test PDF');
                } else {
                    // Synchronous call (Watch out for Uncommitted Work Pending!)
                    pdfBlob = pdfPage.getContentAsPDF();
                }

                // Define File Name
                String title = String.isNotBlank(req.customFileName) ? req.customFileName : 'BLI_' + System.now().format('ddMMyyyy_HHmm');
                if (!title.endsWith('.pdf')) title += '.pdf';

                // Create ContentVersion
                ContentVersion cv = new ContentVersion();
                cv.Title = title;
                cv.PathOnClient = title; // Needs extension
                cv.VersionData = pdfBlob;
                cv.Origin = 'H';
                cv.FirstPublishLocationId = req.recordId; // Links to record automatically
                
                // Add to list for bulk insertion
                filesToInsert.add(cv);
                indexToCvMap.put(i, cv); // Remember which request this file belongs to

            } catch (Exception e) {
                res.errorMessage = e.getMessage();
                // We add the failed result now, the successful ones are updated after insert
                results.add(res); 
            }
        }
        
        // Insert all files at once (Bulkified)
        if (!filesToInsert.isEmpty()) {
            try {
                insert filesToInsert;
                
                // Re-query to get ContentDocumentId (Required for Preview)
                Map<Id, Id> versionToDocIdMap = new Map<Id, Id>();
                for (ContentVersion cv : [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :filesToInsert]) {
                    versionToDocIdMap.put(cv.Id, cv.ContentDocumentId);
                }

                // Build the final result list in the correct order
                // Note: We need to reconstruct the Results list carefully
                List<PDFResult> finalResults = new List<PDFResult>();
                
                for (Integer i = 0; i < requests.size(); i++) {
                    PDFResult res = new PDFResult();
                    if (indexToCvMap.containsKey(i)) {
                        ContentVersion cv = indexToCvMap.get(i);
                        if (cv.Id != null) {
                            res.isSuccess = true;
                            res.contentDocumentId = versionToDocIdMap.get(cv.Id);
                        } else {
                            res.isSuccess = false;
                            res.errorMessage = 'Insert failed without exception.';
                        }
                    } else {
                        // This index failed during generation (catch block)
                        // In a real scenario, you'd handle the list merging better, 
                        // but for Flow inputs usually being size=1, this logic holds.
                        res.isSuccess = false;
                        res.errorMessage = 'Generation failed.';
                    }
                    finalResults.add(res);
                }
                return finalResults;

            } catch (Exception e) {
                // If the INSERT fails
                for (PDFRequest req : requests) {
                    PDFResult res = new PDFResult();
                    res.isSuccess = false;
                    res.errorMessage = 'Insert Error: ' + e.getMessage();
                    results.add(res);
                }
                return results;
            }
        }

        return results;
    }
}