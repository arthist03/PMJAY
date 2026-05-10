import { useState } from 'react';
import { ChevronLeft, ChevronRight } from 'lucide-react';
import '../styles/global.css';

const DataTable = ({ columns, data, itemsPerPage = 25, rowClassName }) => {
    const [currentPage, setCurrentPage] = useState(1);

    const totalPages = Math.ceil(data.length / itemsPerPage);
    const startIndex = (currentPage - 1) * itemsPerPage;
    const currentData = data.slice(startIndex, startIndex + itemsPerPage);

    const handlePrev = () => {
        setCurrentPage(prev => Math.max(prev - 1, 1));
    };

    const handleNext = () => {
        setCurrentPage(prev => Math.min(prev + 1, totalPages));
    };

    if (data.length === 0) {
        return (
            <div className="empty-state">
                <p>No data found.</p>
            </div>
        );
    }

    return (
        <div className="data-table-container">
            <div className="table-wrapper">
                <table className="data-table">
                    <thead>
                        <tr>
                            {columns.map((col, idx) => (
                                <th key={idx} style={{ width: col.width }}>{col.header}</th>
                            ))}
                        </tr>
                    </thead>
                    <tbody>
                        {currentData.map((row, rowIndex) => (
                            <tr key={rowIndex} className={rowClassName ? rowClassName(row) : ''}>
                                {columns.map((col, colIndex) => (
                                    <td key={colIndex}>
                                        {col.render ? col.render(row, startIndex + rowIndex) : row[col.accessor]}
                                    </td>
                                ))}
                            </tr>
                        ))}
                    </tbody>
                </table>
            </div>

            <div className="pagination">
                <span className="pagination-info">
                    Showing {startIndex + 1}-{Math.min(startIndex + itemsPerPage, data.length)} of {data.length}
                </span>
                <div className="pagination-controls">
                    <button
                        className="btn btn-secondary btn-sm"
                        onClick={handlePrev}
                        disabled={currentPage === 1}
                    >
                        <ChevronLeft size={16} />
                    </button>
                    <button
                        className="btn btn-secondary btn-sm"
                        onClick={handleNext}
                        disabled={currentPage === totalPages}
                    >
                        <ChevronRight size={16} />
                    </button>
                </div>
            </div>

            <style>{`
        .data-table-container {
          background: var(--bg-surface);
          border-radius: var(--radius-lg);
          box-shadow: var(--shadow-sm);
          overflow: hidden;
        }

        .table-wrapper {
          overflow-x: auto;
        }

        .data-table {
          width: 100%;
          border-collapse: collapse;
          font-size: 0.875rem;
        }

        .data-table th, .data-table td {
            padding: var(--spacing-md);
            text-align: left;
            border-bottom: 1px solid var(--border-color);
        }

        .data-table th {
            background-color: var(--bg-surface-hover);
            font-weight: 600;
            color: var(--text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.05em;
            font-size: 0.75rem;
        }

        .data-table tr:hover {
            background-color: var(--sidebar-hover);
        }

        .data-table tr.online-row {
            background-color: rgba(34, 197, 94, 0.1);
        }
        .data-table tr.online-row:hover {
            background-color: rgba(34, 197, 94, 0.15);
        }

        .pagination {
            display: flex;
            justify-content: space-between;
            align-items: center;
            padding: var(--spacing-md);
            border-top: 1px solid var(--border-color);
        }

        .pagination-info {
            font-size: 0.875rem;
            color: var(--text-secondary);
        }

        .pagination-controls {
            display: gap;
            gap: var(--spacing-sm);
        }

        .btn-sm {
            padding: 0.25rem 0.5rem;
        }
        
        .empty-state {
            padding: var(--spacing-xl);
            text-align: center;
            color: var(--text-secondary);
            background: var(--bg-surface);
            border-radius: var(--radius-lg);
        }
      `}</style>
        </div>
    );
};

export default DataTable;
