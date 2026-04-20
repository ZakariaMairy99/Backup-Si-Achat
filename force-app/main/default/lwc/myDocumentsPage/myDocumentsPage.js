import { LightningElement } from 'lwc';
import { documents } from 'c/dataService';

export default class MyDocumentsPage extends LightningElement {
    documents = documents;
}