// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/**
 * @title ABIEncoderDemo
 * @author Alex Zambrano Mora
 * @dev This smart contract show different uses of abi.encodePacked in DEFI protocols
 */

contract ABIEncoderDemo {
    //Events to show the codification
    //1._ Para los datos codificados en general
    event DataEncoded(bytes32 indexed hash, bytes encodedData); //indexed: para que quien lo vea acceda más fácil al dato indexado, en este caso el hash
    //2. Uno para el identificador de una pool que se ha creado
    event PoolIdentifierCreated(bytes32 indexed poolId, address token, uint256 rate);
    //3. La posición de compra ó de venta de un usuario en la pool
    event UserPositionEncoded(bytes32 indexed positionId, address user, uint256 amount);

    //Crea el identificador de la Pool, va a recibir 2 tokens y una fee que vamos a cobrar al usuario
    /**
     * @dev This function encodes de pool parameters
     * @param tokenA is the first pool token
     * @param tokenB is the second pool token
     * @param fee is the pool fee
     * @return poolId identifier (unique for this pool)
     */
    function createPoolIdentifier(address tokenA, address tokenB, uint24 fee)
        external
        pure
        returns (bytes32 poolId)
    {
        //We order the tokens: de menor a mayor*
        (address token0, address token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        //Usamos el identificador, y codificamos los parámetros
        //Use of ABI.ENCODEPACKED: Create unique pool identifier
        poolId = keccak256(abi.encodePacked(token0, token1, fee));
    }

    /**
     * @dev Encodes data por a trading position
     * @param user User address
     * @param tokenIn Input token
     * @param tokenOut Output Token
     * @param amountIn Input amount
     * @param minAmountOut cantidad mínima que estamos dispuestos a recibir por nuestro swap
     * @return positionId position identifier
     * @return encodedData encoded position data
     */
    function encodeTradingPosition(
        address user,
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut
    ) external view returns (bytes32 positionId, bytes memory encodedData) {
        //Encode the position data
        encodedData =
            abi.encodePacked(user, tokenIn, tokenOut, amountIn, minAmountOut, block.timestamp); //OJO: en vez de block.timestamp se recomienda siempre crear una variable deadline para evitar los ataques de front running

        //Create the unique identifier for the position
        positionId = keccak256(encodedData);
    }

    /**
     * @dev Encodes parameters por a swap on a DEX (codificar los parámetros que se necesitan para hacer un swapping en DEXes externos)
     * @param path Array of tokens for the swap
     * @param amount Array of amounts
     * @param deadline Transaction deadline
     * @return swapData Encoded swap data
     */
    function encodeSwapData(address[] calldata path, uint256[] calldata amount, uint256 deadline)
        external
        pure
        returns (bytes memory swapData)
    {
        //Comprobamos que las dimensiones de ambos arrays son iguales
        require(path.length == amount.length, "Arrays length missmatch");
        //Codificamos el path, codificamos los datos, y combinamos todo
        //Encode the path
        bytes memory pathData;
        for (uint256 i = 0; i < path.length; i++) {
            pathData = abi.encodePacked(pathData, path[i]);
        }

        //Encode the amounts
        bytes memory amountData;
        for (uint256 i = 0; i < path.length; i++) {
            amountData = abi.encodePacked(amountData, amount[i]);
        }

        //Combinamos todo para sacar el identificador total de la operación
        swapData = abi.encodePacked(pathData, amountData, deadline);
    }

    /**
     * @dev Encodes data for a limit order
     * @param maker maker address
     * @param taker taker address
     * @param tokenIn input token
     * @param tokenOut output token
     * @param amountIn input amount
     * @param amountOut output amount
     * @param nonce unique nonce
     * @return orderHash order hash
     * @return orderData orderData encoded order data
     */
    function encodeLimitOrder(
        address maker,
        address taker,
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 amountOut,
        uint256 nonce
    ) external pure returns (bytes32 orderHash, bytes memory orderData) {
        //Encode the order data
        orderData = abi.encodePacked(
            maker, taker, tokenIn, tokenOut, amountIn, amountOut, nonce, "LIMIT_ORDER_V1"
        );

        //Create the order hash
        orderHash = keccak256(orderData);
    }

    /**
     * @dev encodes data for a yield farming position
     * @param user User address
     * @param poolId Pool identifier
     * @param amount Staked amount
     * @param startTime Start time de nuestra posición
     * @return positionId Position Identifier
     */
    function encodeYieldPosition(address user, bytes32 poolId, uint256 amount, uint256 startTime)
        external
        pure
        returns (bytes32 positionId)
    {
        positionId = keccak256(abi.encodePacked(user, poolId, amount, startTime, "YIELD_POSITION"));
    }

    /**
     * @dev Encode data for a flash loan
     * @param token Flash loan token
     * @param amount Loan amount
     * @param callbackData Callback data
     * @return flashData Encoded flash loan data
     */
    function encodeFlashLoanData(address token, uint256 amount, bytes calldata callbackData)
        external
        pure
        returns (bytes memory flashData)
    {
        flashData = abi.encodePacked(token, amount, callbackData, "FLASH_LOAN_V1");
    }

    /**
     * @dev Encodes parameters for a staking pool
     * @param token Token address
     * @param rewardRate Reward rate
     * @param lockPeriod Lock period
     * @param maxStakers Maximum number of stakers
     * @return poolConfig Encoded configuration data
     */
    function encodeStakingPoolConfig(
        address token,
        uint256 rewardRate,
        uint256 lockPeriod,
        uint256 maxStakers
    ) external view returns (bytes memory poolConfig) {
        poolConfig = abi.encodePacked(token, rewardRate, lockPeriod, maxStakers, block.timestamp);
    }

    /**
     * @dev Creates a unique hash for a user across multiple pools
     * @param user User address
     * @param poolIds Array of pool identifiers
     * @return userHash Unique user hash
     */
    function createUserMultiPoolHash(address user, bytes32[] calldata poolIds)
        external
        pure
        returns (bytes32 userHash)
    {
        bytes memory data = abi.encodePacked(user);
        for (uint256 i = 0; i < poolIds.length; i++) {
            data = abi.encodePacked(data, poolIds[i]);
        }
        data = abi.encodePacked(data, "MULTI_POOL_USER");
        userHash = keccak256(data);
    }

    /**
     * @dev Encodes data for a yield farming strategy
     * @param strategyName Name of the strategy
     * @param pools Array of involved pools
     * @param weights Array of weights for each pool
     * @return strategyData Encoded strategy data
     */
    function encodeYieldStrategy(
        string calldata strategyName,
        address[] calldata pools,
        uint256[] calldata weights
    ) external pure returns (bytes memory strategyData) {
        require(pools.length == weights.length, "Arrays length mismatch");

        // Encode strategy name
        bytes memory nameData = abi.encodePacked(strategyName);

        // Encode pools
        bytes memory poolsData;
        for (uint256 i = 0; i < pools.length; i++) {
            poolsData = abi.encodePacked(poolsData, pools[i]);
        }

        // Encode weights
        bytes memory weightsData;
        for (uint256 i = 0; i < weights.length; i++) {
            weightsData = abi.encodePacked(weightsData, weights[i]);
        }

        // Combine everything
        strategyData = abi.encodePacked(nameData, poolsData, weightsData, "YIELD_STRATEGY_V1");
    }

    /**
     * @dev Demonstrates encoding data for a cross-chain bridge
     * @param sourceChain Source chain
     * @param targetChain Target chain
     * @param token Token to transfer
     * @param amount Amount
     * @param recipient Recipient
     * @return bridgeData Encoded bridge data
     */
    function encodeCrossChainBridgeData(
        uint256 sourceChain,
        uint256 targetChain,
        address token,
        uint256 amount,
        address recipient
    ) external pure returns (bytes memory bridgeData) {
        bridgeData = abi.encodePacked(
            sourceChain, targetChain, token, amount, recipient, "CROSS_CHAIN_BRIDGE"
        );
    }

    /**
     * @dev Encodes data for a trailing stop order
     * @param user User address
     * @param token Token to sell
     * @param amount Amount to sell
     * @param trailingPercent Trailing percentage
     * @param activationPrice Activation price
     * @return trailingStopData Encoded order data
     */
    function encodeTrailingStopOrder(
        address user,
        address token,
        uint256 amount,
        uint256 trailingPercent,
        uint256 activationPrice
    ) external pure returns (bytes memory trailingStopData) {
        trailingStopData = abi.encodePacked(
            user, token, amount, trailingPercent, activationPrice, "TRAILING_STOP_ORDER"
        );
    }

    /**
     * @dev Encodes data for a take profit order
     * @param user User address
     * @param token Token to sell
     * @param amount Amount to sell
     * @param takeProfitPrice Take profit price
     * @return takeProfitData Encoded order data
     */
    function encodeTakeProfitOrder(
        address user,
        address token,
        uint256 amount,
        uint256 takeProfitPrice
    ) external pure returns (bytes memory takeProfitData) {
        takeProfitData = abi.encodePacked(user, token, amount, takeProfitPrice, "TAKE_PROFIT_ORDER");
    }

    /**
     * @dev Encodes data for a stop loss order
     * @param user User address
     * @param token Token to sell
     * @param amount Amount to sell
     * @param stopPrice Stop loss price
     * @param triggerPrice Trigger price
     * @return stopLossData Encoded order data
     */
    function encodeStopLossOrder(
        address user,
        address token,
        uint256 amount,
        uint256 stopPrice,
        uint256 triggerPrice
    ) external pure returns (bytes memory stopLossData) {
        stopLossData = abi.encodePacked(
            user, token, amount, stopPrice, triggerPrice, "STOP_LOSS_ORDER"
        );
    }

    /**
     * @dev Creates a unique identifier for a DeFi transaction
     * @param txType Transaction type
     * @param user User
     * @param timestamp Timestamp
     * @param nonce Unique nonce
     * @return txId Unique transaction identifier
     */
    function createDeFiTransactionId(
        string calldata txType,
        address user,
        uint256 timestamp,
        uint256 nonce
    ) external pure returns (bytes32 txId) {
        txId = keccak256(abi.encodePacked(txType, user, timestamp, nonce, "DEFI_TX"));
    }
}
