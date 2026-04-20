public with sharing class SimpleApprovalInvoker {
    // Minimal invoker used only to satisfy compile-time dependency for site pages.
    // It intentionally does not perform real approval logic. Replace or extend
    // with real behavior once full approval classes are deployed.
    public static void approvProcessAction(Id recordId, String comment, Boolean isApprove){
        // no-op for now; log for debugging
        System.debug('SimpleApprovalInvoker invoked for record: ' + recordId + ' isApprove=' + isApprove + ' comment=' + comment);
    }
}