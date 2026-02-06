"use client";

import { useState } from "react";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract } from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const VAULT_ADDRESS = "0xB6360b93263C564f73435d10CEd362BD9fe67295";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [depAmt, setDepAmt] = useState("");
  const [wdAmt, setWdAmt] = useState("");

  const { data: totalShares } = useScaffoldReadContract({ contractName: "CLAWDVault", functionName: "totalShares" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDVault", functionName: "totalBurned" });
  const { data: totalRewards } = useScaffoldReadContract({ contractName: "CLAWDVault", functionName: "totalRewardsAdded" });
  const { data: myShares } = useScaffoldReadContract({ contractName: "CLAWDVault", functionName: "shares", args: [address] });
  const { data: myValue } = useScaffoldReadContract({ contractName: "CLAWDVault", functionName: "shareValue", args: [address] });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, VAULT_ADDRESS] });

  const { writeContractAsync: writeVault } = useScaffoldWriteContract("CLAWDVault");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const needsApproval = !allowance || allowance < parseUnits("1000000", 18);

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🏦</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Vault</h2>
          <p className="opacity-60">Deposit CLAWD. Earn yield. 1% burned on withdrawal.</p>
        </div>

        <div className="grid grid-cols-3 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{formatClawd(totalShares)}</p>
            <p className="text-xs opacity-60">TVL (shares)</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-success">{formatClawd(totalRewards)}</p>
            <p className="text-xs opacity-60">Rewards Added</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
        </div>

        {address && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <h3 className="font-bold mb-3">Your Position</h3>
            <div className="grid grid-cols-2 gap-3 mb-4">
              <div className="text-center"><p className="font-bold">{formatClawd(myShares)}</p><p className="text-xs opacity-60">Shares</p></div>
              <div className="text-center"><p className="font-bold text-primary">{formatClawd(myValue)}</p><p className="text-xs opacity-60">Value</p></div>
            </div>

            {needsApproval ? (
              <button className="btn btn-warning w-full mb-3" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [VAULT_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve CLAWD</button>
            ) : (
              <>
                <div className="flex gap-2 mb-3">
                  <input className="input input-bordered flex-1" type="number" placeholder="Deposit amount" value={depAmt} onChange={e => setDepAmt(e.target.value)} />
                  <button className="btn btn-primary" onClick={async () => { if (!depAmt) return; try { await writeVault({ functionName: "deposit", args: [parseUnits(depAmt, 18)] }); setDepAmt(""); } catch {} }}>Deposit</button>
                </div>
                <div className="flex gap-2">
                  <input className="input input-bordered flex-1" type="number" placeholder="Withdraw shares" value={wdAmt} onChange={e => setWdAmt(e.target.value)} />
                  <button className="btn btn-error" onClick={async () => { if (!wdAmt) return; try { await writeVault({ functionName: "withdraw", args: [parseUnits(wdAmt, 18)] }); setWdAmt(""); } catch {} }}>Withdraw</button>
                </div>
              </>
            )}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
