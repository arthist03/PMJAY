import ExcelJS from "exceljs";

export const useExport = () => {
  const exportToExcel = async (data, fileName) => {
    const fileExtension = ".xlsx";

    const workbook = new ExcelJS.Workbook();
    const worksheet = workbook.addWorksheet("data");

    // Add headers from first data object keys
    if (data.length > 0) {
      worksheet.columns = Object.keys(data[0]).map((key) => ({
        header: key,
        key: key,
        width: 20,
      }));
    }

    // Add rows
    data.forEach((row) => worksheet.addRow(row));

    // Generate buffer and download
    const buffer = await workbook.xlsx.writeBuffer();
    const blob = new Blob([buffer], {
      type: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    });
    const url = window.URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = fileName + fileExtension;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    window.URL.revokeObjectURL(url);
  };

  return { exportToExcel };
};
