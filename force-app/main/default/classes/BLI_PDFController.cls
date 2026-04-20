public class BLI_PDFController {

    public String companyName { get; set; }
    public String companyLogo { get; set; }

    public BLI_PDFController(ApexPages.StandardController stdController) {
        getCompanyMetadata();
    }

    /**
     * Récupère les données de la métadonnée personnalisée CompanyPalette__mdt
     */
    private void getCompanyMetadata() {
        try {
            // Récupérer la métadonnée avec GroupName = 'Bel'
            List<CompanyPalette__mdt> metadataList = [
                SELECT GroupName__c, Logo__c
                FROM CompanyPalette__mdt
                WHERE GroupName__c = 'Bel'
                LIMIT 1
            ];

            if (!metadataList.isEmpty()) {
                CompanyPalette__mdt metadata = metadataList[0];
                companyName = metadata.GroupName__c != null 
                    ? metadata.GroupName__c 
                    : 'Bel';

                companyLogo = metadata.Logo__c != null 
                    ? metadata.Logo__c 
                    : '';
            } else {
                companyName = 'Bel';
                companyLogo = '';
            }

        } catch (Exception e) {
            System.debug('Erreur lors de la récupération des métadonnées: ' + e.getMessage());
            companyName = 'Bel';
            companyLogo = '';
        }
    }
}