import { useEffect, useState } from 'react';
import '../styles/global.css';

const StatCard = ({ index = 0, icon: Icon, title, value, color, delay = 0 }) => {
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

    const isUp = index % 2 === 0;

    return (
        <div className={`triangle-wrapper ${!isUp ? 'is-down' : ''}`} style={{ animationDelay: `${delay}ms` }}>
            <div className={`triangle-card ${isUp ? 'triangle-up' : 'triangle-down'}`}>
                <div className="triangle-content">
                    <div className="stat-icon-wrapper" style={{ backgroundColor: `${color}20`, color: color }}>
                        <Icon size={24} />
                    </div>
                    <h3 className="stat-value">{typeof value === 'number' ? count : value}</h3>
                    <p className="stat-title">{title}</p>
                </div>
            </div>
            <style>{`
        .triangle-wrapper {
            width: 220px;
            height: 200px;
            position: relative;
            flex-shrink: 0;
            opacity: 0;
            animation: slideUp 0.5s ease-out forwards;
            filter: drop-shadow(0 4px 6px rgba(0,0,0,0.2));
            transition: transform 0.2s, filter 0.2s;
            cursor: pointer;
        }

        .triangle-wrapper.is-down {
            /* No vertical shift needed, we will use horizontal separation */
        }

        .triangle-wrapper ~ .triangle-wrapper {
            margin-left: -100px; /* 220px width / 2 = 110px. Overlapping by 100px leaves a perfect 10px horizontal gap! */
        }

        .triangle-wrapper:hover {
            z-index: 10;
            transform: translateY(-5px) scale(1.03);
            filter: drop-shadow(0 8px 15px rgba(0,0,0,0.5));
        }

        .triangle-card {
            width: 100%;
            height: 100%;
            background: var(--bg-surface);
            display: flex;
            justify-content: center;
            align-items: center;
            transition: background 0.2s, transform 0.2s;
        }

        .triangle-wrapper:hover .triangle-card {
            background: var(--bg-surface-hover);
        }

        .triangle-up {
            clip-path: polygon(50% 0%, 0% 100%, 100% 100%);
            align-items: flex-end;
            padding-bottom: 20px;
        }

        .triangle-down {
            clip-path: polygon(0% 0%, 100% 0%, 50% 100%);
            align-items: flex-start;
            padding-top: 20px;
        }

        .triangle-content {
            display: flex;
            flex-direction: column;
            align-items: center;
            text-align: center;
            width: 100px;
            gap: 2px;
        }

        .stat-icon-wrapper {
            width: 36px;
            height: 36px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            margin-bottom: 2px;
        }

        .stat-icon-wrapper svg {
            width: 18px;
            height: 18px;
        }

        .stat-value {
            font-size: 1.3rem;
            font-weight: 800;
            line-height: 1.1;
            font-family: 'JetBrains Mono', monospace;
            color: var(--text-main);
        }

        .stat-title {
            font-size: 0.7rem;
            color: var(--text-secondary);
            margin-top: 0px;
            font-weight: 600;
            line-height: 1.2;
            word-spacing: -1px;
        }

        @keyframes slideUp {
          from { opacity: 0; transform: translateY(20px); }
          to { opacity: 1; transform: translateY(0); }
        }
      `}</style>
        </div>
    );
};

export default StatCard;
