import { useEffect, useState } from 'react';
import '../styles/global.css';

const StatCard = ({ icon: Icon, title, value, color, delay = 0 }) => {
    const [count, setCount] = useState(0);

    useEffect(() => {
        let start = 0;
        const end = parseInt(value, 10) || 0;
        if (start === end) return;

        const duration = 1000;
        const increment = end / (duration / 16); // 60fps

        const timer = setInterval(() => {
            start += increment;
            if (start >= end) {
                setCount(end);
                clearInterval(timer);
            } else {
                setCount(Math.ceil(start));
            }
        }, 16);

        return () => clearInterval(timer);
    }, [value]);

    return (
        <div className="card stat-card" style={{ animationDelay: `${delay}ms` }}>
            <div className="stat-icon-wrapper" style={{ backgroundColor: `${color}20`, color: color }}>
                <Icon size={24} />
            </div>
            <div className="stat-content">
                <h3 className="stat-value">{typeof value === 'number' ? count : value}</h3>
                <p className="stat-title">{title}</p>
            </div>
            <style>{`
        .stat-card {
          display: flex;
          align-items: center;
          gap: var(--spacing-md);
          opacity: 0;
          animation: slideUp 0.5s ease-out forwards;
        }

        @keyframes slideUp {
          from { opacity: 0; transform: translateY(20px); }
          to { opacity: 1; transform: translateY(0); }
        }

        .stat-icon-wrapper {
          width: 48px;
          height: 48px;
          border-radius: 50%;
          display: flex;
          align-items: center;
          justify-content: center;
          flex-shrink: 0;
        }

        .stat-content {
          display: flex;
          flex-direction: column;
        }

        .stat-value {
          font-size: 1.5rem;
          font-weight: 700;
          line-height: 1.2;
          font-family: 'JetBrains Mono', monospace;
        }

        .stat-title {
          font-size: 0.875rem;
          color: var(--text-secondary);
          margin-top: 2px;
        }
      `}</style>
        </div>
    );
};

export default StatCard;
