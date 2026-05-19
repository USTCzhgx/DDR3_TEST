import fs from 'node:fs/promises';
import { FileBlob, SpreadsheetFile } from '@oai/artifact-tool';
const input = await FileBlob.load('D:/work/DDR3_TEST/DDR3 HTOL测试系统方案规划.xlsx');
const wb = await SpreadsheetFile.importXlsx(input);
const summary = await wb.inspect({ kind: 'workbook,sheet,table,region', maxChars: 12000, tableMaxRows: 20, tableMaxCols: 12, tableMaxCellChars: 80 });
console.log(summary.ndjson);
