export const supplier = {
  id: 'SUP-001',
  name: 'Global Tech Components',
  address: {
    street: '123 Innovation Drive',
    city: 'Techville',
    state: 'CA',
    zip: '94043',
    country: 'USA',
  },
  primaryContact: {
    name: 'Jane Doe',
    email: 'jane.doe@globaltech.com',
    phone: '555-123-4567',
  },
  memberSince: '2021-06-15',
};

export const offers = [
  { id: 'OFF-1024', date: '2024-07-20', amount: 15000, status: 'Acceptée', product: 'Microprocessors Gen X' },
  { id: 'OFF-1023', date: '2024-07-18', amount: 8200, status: 'En cours d\'examen', product: 'DDR5 RAM Modules' },
  { id: 'OFF-1022', date: '2024-07-15', amount: 25000, status: 'Acceptée', product: 'Solid State Drives 2TB' },
  { id: 'OFF-1021', date: '2024-07-10', amount: 5500, status: 'Rejetée', product: 'Power Supply Units' },
  { id: 'OFF-1020', date: '2024-07-05', amount: 12500, status: 'Acceptée', product: 'Cooling Fans' },
  { id: 'OFF-1019', date: '2024-06-28', amount: 3000, status: 'Soumise', product: 'Case Screws Bulk' },
];

export const purchaseOrders = [
  { id: 'PO-9876', date: '2024-07-22', amount: 15000, status: 'Émis', description: 'Microprocessors Gen X' },
  { id: 'PO-9875', date: '2024-07-16', amount: 25000, status: 'En cours', description: 'Solid State Drives 2TB' },
  { id: 'PO-9874', date: '2024-07-06', amount: 12500, status: 'Terminé', description: 'Cooling Fans' },
  { id: 'PO-9873', date: '2024-06-15', amount: 45000, status: 'Terminé', description: 'Motherboards Z-Series' },
];

export const bills = [
  { id: 'BILL-5501', poId: 'PO-9875', dueDate: '2024-08-15', amount: 25000, status: 'En attente' },
  { id: 'BILL-5500', poId: 'PO-9874', dueDate: '2024-08-05', amount: 12500, status: 'Payée' },
  { id: 'BILL-5499', poId: 'PO-9873', dueDate: '2024-07-15', amount: 45000, status: 'Payée' },
  { id: 'BILL-5498', poId: 'PO-9870', dueDate: '2024-06-20', amount: 18000, status: 'En retard' },
];

export const documents = [
    { id: 'DOC-001', name: 'W-9 Form 2024.pdf', type: 'PDF', category: 'Conformité', uploadDate: '2024-01-15', size: '1.2 MB' },
    { id: 'DOC-002', name: 'Supplier Agreement v3.docx', type: 'Word', category: 'Contrat', uploadDate: '2023-11-20', size: '350 KB' },
    { id: 'DOC-003', name: 'ISO 9001 Certificate.pdf', type: 'PDF', category: 'Certificat', uploadDate: '2024-05-10', size: '4.5 MB' },
    { id: 'DOC-004', name: 'Insurance Policy.png', type: 'Image', category: 'Conformité', uploadDate: '2024-06-01', size: '8.1 MB' },
    { id: 'DOC-005', name: 'Quarterly Report Q2.xlsx', type: 'Spreadsheet', category: 'Autre', uploadDate: '2024-07-05', size: '780 KB' },
];