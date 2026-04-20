public with sharing class AgentChatController {
    
    private static final String AGENT_API_NAME = 'Service_Agent_portail';

    @AuraEnabled
    public static Map<String, String> sendMessage(String userMessage, String sessionId) {
        try {
            Invocable.Action action = Invocable.Action.createCustomAction(
                'generateAiAgentResponse', 
                AGENT_API_NAME
            );
            
            action.setInvocationParameter('userMessage', userMessage);
            
            if (sessionId != null && sessionId != '') {
                action.setInvocationParameter('sessionId', sessionId);
            }

            List<Invocable.Action.Result> results = action.invoke();
            
            if (results != null && !results.isEmpty()) {
                Invocable.Action.Result result = results[0];
                
                if (result.isSuccess()) {
                    String rawResponse = (String) result.getOutputParameters().get('agentResponse');
                    String newSession  = (String) result.getOutputParameters().get('sessionId');
                    
                    String cleanResponse = rawResponse;
                    try {
                        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(rawResponse);
                        if (parsed.containsKey('value')) {
                            cleanResponse = (String) parsed.get('value');
                        }
                    } catch(Exception parseEx) {
                        cleanResponse = rawResponse;
                    }
                    
                    System.debug('Response: ' + cleanResponse);
                    
                    return new Map<String, String>{
                        'response'  => cleanResponse != null ? cleanResponse : 'Pas de réponse',
                        'sessionId' => newSession   != null ? newSession    : ''
                    };
                } else {
                    System.debug('Erreur: ' + result.getErrors());
                    throw new AuraHandledException('Erreur agent: ' + result.getErrors());
                }
            }
            
            return new Map<String, String>{
                'response'  => 'Pas de réponse reçue',
                'sessionId' => ''
            };

        } catch(Exception e) {
            System.debug('ERREUR: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static String initSession() {
        return '';
    }
}