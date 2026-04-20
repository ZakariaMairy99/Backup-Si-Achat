public with sharing class StockJSONParsor {
    
    @InvocableMethod(label='Convertir JSON en Objets de Livraison' category='Stock')
    public static List<String> parseJSON(List<String> jsonData) {
        List<String> allResults = new List<String>();

        for(String jsonStr : jsonData) {
            // On transforme le JSON en liste de Wrappers
            List<StockDeliveryController.LineWrapper> lines = (List<StockDeliveryController.LineWrapper>) JSON.deserialize(jsonStr, List<StockDeliveryController.LineWrapper>.class);
            // Sérialiser la liste résultante en String (type supporté par InvocableMethod)
            allResults.add(JSON.serialize(lines));
        }
        return allResults;
    }
}