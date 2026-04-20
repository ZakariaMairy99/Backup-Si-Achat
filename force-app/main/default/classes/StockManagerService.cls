/*public without sharing class StockManagerService {

    @InvocableMethod(label='Traiter Livraison Complète' category='Stock')
    public static List<Id> processFullDelivery(List<FlowInput> inputs) {
        if (inputs == null || inputs.isEmpty()) return null;
        FlowInput input = inputs[0];
        
        List<Object> rawData = (List<Object>)JSON.deserializeUntyped(input.jsonOutput);

        // 0. Analyse préliminaire des données pour vérifier s'il y a quelque chose à livrer
        Map<Id, Decimal> currentDeliveryByLine = new Map<Id, Decimal>();
        Map<Id, Decimal> stockToUpdateMap = new Map<Id, Decimal>();
        Set<Id> lineIds = new Set<Id>();
        
        for (Object obj : rawData) {
            Map<String, Object> row = (Map<String, Object>)obj;
            Decimal qty = Decimal.valueOf(String.valueOf(row.get('qtyToDeliver')));
            if (qty > 0) {
                Id lId = (Id)row.get('lineId');
                lineIds.add(lId);
                currentDeliveryByLine.put(lId, qty);
                stockToUpdateMap.put((Id)row.get('stockProduitId'), qty);
            }
        }

        // Si aucune quantité n'est saisie, on arrête tout ici avant de créer les records
        if(lineIds.isEmpty()) return null;
        
        // 1. Récupération des Record Types
        Id recRTId = Schema.SObjectType.Reception__c.getRecordTypeInfosByDeveloperName().get('ParQuantity').getRecordTypeId();
        Id lrRTId = Schema.SObjectType.ReceptionLine__c.getRecordTypeInfosByDeveloperName().get('ParQuantity').getRecordTypeId();

        // 2. Récupérer la Demande d'achat (Parent)
        PurchaseOrder__c po = [SELECT Id, Entity__c, status__c, Supplier__c FROM PurchaseOrder__c WHERE Id = :input.purchaseOrderId LIMIT 1];

        // 3. Création du BLI
        Bon_livraison_interne__c bli = new Bon_livraison_interne__c(
            Demande_source__c = input.purchaseOrderId,
            Date_de_livraison__c = System.today(),
            Entite__c = po.Entity__c
        );
        insert bli;

        // 4. Création de la Réception
        Reception__c rec = new Reception__c(
            PurchaseOrder__c = input.purchaseOrderId, 
            ReceptionDate__c = System.today(),
            RecordTypeId = recRTId,
            Provider__c = po.Supplier__c,
            Status__c = 'Approuvée' 
        );
        insert rec;

        // 6. Récupération des données pour calculs
        Map<Id, PurchasingLine__c> pLines = new Map<Id, PurchasingLine__c>(
            [SELECT Id, Quantity__c, TTCAmount__c, Quantite_livree__c FROM PurchasingLine__c WHERE Id IN :lineIds]
        );
        
        Map<Id, Stock_produit__c> stocksMap = new Map<Id, Stock_produit__c>(
            [SELECT Id, Quantite__c FROM Stock_produit__c WHERE Id IN :stockToUpdateMap.keySet()]
        );

        // 7. Création des Enfants (Lignes de réception et Mouvements)
        List<Mouvement_stock__c> mvmtsToCreate = new List<Mouvement_stock__c>();
        List<ReceptionLine__c> lrToCreate = new List<ReceptionLine__c>();

        for (Object obj : rawData) {
            Map<String, Object> row = (Map<String, Object>)obj;
            Id lId = (Id)row.get('lineId');
            Id sId = (Id)row.get('stockProduitId');
            Decimal q = Decimal.valueOf(String.valueOf(row.get('qtyToDeliver')));

            if (q > 0 && stocksMap.containsKey(sId)) {
                Stock_produit__c currentStock = stocksMap.get(sId);
                PurchasingLine__c pl = pLines.get(lId);

                // Mise à jour cumulée de la ligne d'achat
                Decimal dejaLivre = pl.Quantite_livree__c == null ? 0 : pl.Quantite_livree__c;
                pl.Quantite_livree__c = dejaLivre + q;

                // Calcul financier pour la ligne de réception
                Decimal ttcTotal = pl.TTCAmount__c != null ? pl.TTCAmount__c : 0;
                Decimal qtyTotal = pl.Quantity__c != null && pl.Quantity__c > 0 ? pl.Quantity__c : 1;
                Decimal amountForThisReception = (ttcTotal / qtyTotal) * q;

                // A. Création Ligne de Réception
                ReceptionLine__c lr = new ReceptionLine__c();
                lr.Reception__c = rec.Id;
                lr.PurchasingLine__c = lId;
                lr.Product__c = (Id)row.get('productId');
                lr.ReceivedQuantity__c = q;
                lr.ReceivedTTCAmount__c = amountForThisReception;
                lr.RecordTypeId = lrRTId;
                lrToCreate.add(lr);

                // B. Création Mouvement de Stock
                Mouvement_stock__c m = new Mouvement_stock__c();
                m.Bon_de_Livraison_Interne__c = bli.Id;
                m.R_ception__c = rec.Id; 
                m.Stock__c = input.selectedStockId;
                m.Stock_produit__c = sId;
                m.Quantit_mouvement__c = q;
                m.Ligne_d_achat__c = lId;
                m.Produit__c = (Id)row.get('productId');
                m.Type_de_mouvement__c = 'Sortie';
                m.Date_mouvement__c = System.now();
                m.Demande_d_achat__c = input.purchaseOrderId;
                m.Stock_avant_mouvement__c = currentStock.Quantite__c;
                m.Stock_apres_mouvement__c = currentStock.Quantite__c - q;
                mvmtsToCreate.add(m);
                
                // Déduction du stock en mémoire
                currentStock.Quantite__c -= q;
            }
        }

        // 8. Sauvegardes
        if (!lrToCreate.isEmpty()) insert lrToCreate;
        if (!mvmtsToCreate.isEmpty()) insert mvmtsToCreate;
        if (!stocksMap.isEmpty()) update stocksMap.values();
        update pLines.values(); 

        // 9. Statut Final
        List<PurchasingLine__c> allLines = [SELECT Id, Quantity__c, Quantite_livree__c FROM PurchasingLine__c WHERE PurchaseOrder__c = :input.purchaseOrderId];
        Boolean isEverythingDelivered = true;
        for (PurchasingLine__c line : allLines) {
            Decimal total = line.Quantite_livree__c == null ? 0 : line.Quantite_livree__c;
            if (total < line.Quantity__c) { isEverythingDelivered = false; break; }
        }
        po.status__c = isEverythingDelivered ? 'Livrée' : 'Partiellement livrée';
        update po;

        return new List<Id>{bli.Id};
    }

    public class FlowInput {
        @InvocableVariable(required=true) public String jsonOutput;
        @InvocableVariable(required=true) public Id purchaseOrderId;
        @InvocableVariable(required=true) public Id selectedStockId;
    }
}*/
public without sharing class StockManagerService {

    @InvocableMethod(label='Traiter Livraison Complète' category='Stock')
    public static List<Id> processFullDelivery(List<FlowInput> inputs) {
        if (inputs == null || inputs.isEmpty()) return null;
        FlowInput input = inputs[0];
        
        if (String.isBlank(input.jsonOutput)) return null;

        List<Object> rawData = (List<Object>)JSON.deserializeUntyped(input.jsonOutput);

        // 1. Analyse préliminaire et collecte des IDs
        Map<Id, Decimal> stockToUpdateMap = new Map<Id, Decimal>();
        Set<Id> lineIds = new Set<Id>();
        Set<Id> stockIds = new Set<Id>();
        
        for (Object obj : rawData) {
            Map<String, Object> row = (Map<String, Object>)obj;
            Decimal qty = row.get('qtyToDeliver') != null ? Decimal.valueOf(String.valueOf(row.get('qtyToDeliver'))) : 0;
            if (qty > 0) {
                lineIds.add((Id)row.get('lineId'));
                stockIds.add((Id)row.get('stockProduitId'));
            }
        }

        if(lineIds.isEmpty()) return null;
        
        // 2. Récupération des données nécessaires (PO, Lignes d'achat, Stocks)
        PurchaseOrder__c po = [SELECT Id, Entity__c, status__c, Supplier__c FROM PurchaseOrder__c WHERE Id = :input.purchaseOrderId LIMIT 1];
        
        Map<Id, PurchasingLine__c> pLines = new Map<Id, PurchasingLine__c>(
            [SELECT Id, Quantity__c, TTCAmount__c, Quantite_livree__c FROM PurchasingLine__c WHERE Id IN :lineIds]
        );
        
        Map<Id, Stock_produit__c> stocksMap = new Map<Id, Stock_produit__c>(
            [SELECT Id, Quantite__c FROM Stock_produit__c WHERE Id IN :stockIds]
        );

        // 3. Récupération des Record Types
        Id recRTId = Schema.SObjectType.Reception__c.getRecordTypeInfosByDeveloperName().get('ParQuantity').getRecordTypeId();
        Id lrRTId = Schema.SObjectType.ReceptionLine__c.getRecordTypeInfosByDeveloperName().get('ParQuantity').getRecordTypeId();

        // 4. Début des opérations DML (Utilisation d'un bloc Try/Catch)
        Savepoint sp = Database.setSavepoint(); // Permet d'annuler tout si une erreur survient à la fin
        
        try {
            // A. Création du Bon de Livraison Interne (BLI)
            Bon_livraison_interne__c bli = new Bon_livraison_interne__c(
                Demande_source__c = input.purchaseOrderId,
                Date_de_livraison__c = System.today(),
                Entite__c = po.Entity__c
            );
            insert bli;

            // B. Création de la Réception (Header)
            Reception__c rec = new Reception__c(
                PurchaseOrder__c = input.purchaseOrderId, 
                ReceptionDate__c = System.today(),
                RecordTypeId = recRTId,
                Provider__c = po.Supplier__c,
                Status__c = 'Approuvée' 
            );
            insert rec;

            List<Mouvement_stock__c> mvmtsToCreate = new List<Mouvement_stock__c>();
            List<ReceptionLine__c> lrToCreate = new List<ReceptionLine__c>();

            // 5. Boucle de traitement des lignes avec CONTRÔLES
            for (Object obj : rawData) {
                Map<String, Object> row = (Map<String, Object>)obj;
                Id lId = (Id)row.get('lineId');
                Id sId = (Id)row.get('stockProduitId');
                Decimal q = row.get('qtyToDeliver') != null ? Decimal.valueOf(String.valueOf(row.get('qtyToDeliver'))) : 0;

                if (q > 0) {
                    if (!stocksMap.containsKey(sId)) throw new AuraHandledException('Stock technique introuvable.');
                    
                    Stock_produit__c currentStock = stocksMap.get(sId);
                    PurchasingLine__c pl = pLines.get(lId);

                    // --- CONDITION 1 : Vérification du Stock Disponible ---
                    if (currentStock.Quantite__c < q) {
                        throw new AuraHandledException('Stock insuffisant pour le produit sélectionné. Disponible: ' + currentStock.Quantite__c + ', Demandé: ' + q);
                    }

                    // --- CONDITION 2 : Vérification Over-Delivery (Sur-livraison) ---
                    Decimal dejaLivre = pl.Quantite_livree__c == null ? 0 : pl.Quantite_livree__c;
                    Decimal resteALivrer = pl.Quantity__c - dejaLivre;
                    if (q > resteALivrer) {
                        throw new AuraHandledException('Impossible de livrer ' + q + '. Le reste à livrer sur la ligne est de ' + resteALivrer);
                    }

                    // Calcul financier (Sécurité Division par zéro)
                    Decimal ttcTotal = pl.TTCAmount__c != null ? pl.TTCAmount__c : 0;
                    Decimal qtyTotal = (pl.Quantity__c != null && pl.Quantity__c > 0) ? pl.Quantity__c : 1;
                    Decimal amountForThisReception = (ttcTotal / qtyTotal) * q;

                    // Mise à jour de la ligne d'achat en mémoire
                    pl.Quantite_livree__c = dejaLivre + q;

                    // A. Préparation Ligne de Réception
                    lrToCreate.add(new ReceptionLine__c(
                        Reception__c = rec.Id,
                        PurchasingLine__c = lId,
                        Product__c = (Id)row.get('productId'),
                        ReceivedQuantity__c = q,
                        ReceivedTTCAmount__c = amountForThisReception,
                        RecordTypeId = lrRTId
                    ));

                    // B. Préparation Mouvement de Stock
                    mvmtsToCreate.add(new Mouvement_stock__c(
                        Bon_de_Livraison_Interne__c = bli.Id,
                        R_ception__c = rec.Id, 
                        Stock__c = input.selectedStockId,
                        Stock_produit__c = sId,
                        Quantit_mouvement__c = q,
                        Ligne_d_achat__c = lId,
                        Produit__c = (Id)row.get('productId'),
                        Type_de_mouvement__c = 'Sortie',
                        Date_mouvement__c = System.now(),
                        Demande_d_achat__c = input.purchaseOrderId,
                        Stock_avant_mouvement__c = currentStock.Quantite__c,
                        Stock_apres_mouvement__c = currentStock.Quantite__c - q
                    ));
                    
                    // Déduction du stock en mémoire (Avant l'update final)
                    currentStock.Quantite__c -= q;
                }
            }

            // 6. Sauvegardes finales
            if (!lrToCreate.isEmpty()) insert lrToCreate;
            if (!mvmtsToCreate.isEmpty()) insert mvmtsToCreate;
            update stocksMap.values();
            update pLines.values(); 

            // 7. Mise à jour du Statut du PO
            List<PurchasingLine__c> allLines = [SELECT Id, Quantity__c, Quantite_livree__c FROM PurchasingLine__c WHERE PurchaseOrder__c = :input.purchaseOrderId];
            Boolean isEverythingDelivered = true;
            for (PurchasingLine__c line : allLines) {
                Decimal total = line.Quantite_livree__c == null ? 0 : line.Quantite_livree__c;
                if (total < line.Quantity__c) { isEverythingDelivered = false; break; }
            }
            po.status__c = isEverythingDelivered ? 'Livrée' : 'Partiellement livrée';
            update po;

            return new List<Id>{bli.Id};

        } catch (Exception e) {
            Database.rollback(sp); // Annule toutes les insertions si une erreur arrive au milieu
            throw new AuraHandledException('Erreur lors du traitement : ' + e.getMessage());
        }
    }

    public class FlowInput {
        @InvocableVariable(required=true) public String jsonOutput;
        @InvocableVariable(required=true) public Id purchaseOrderId;
        @InvocableVariable(required=true) public Id selectedStockId;
    }
}